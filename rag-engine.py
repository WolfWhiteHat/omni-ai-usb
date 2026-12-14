#!/usr/bin/env python3
"""
OMNI-AI v3.5 — Motor RAG Local con Base de Datos Vectorial SQLite (Zero Dependencies)
Usa exclusivamente la librería estándar de Python 3 + BGE-M3 (/v1/embeddings) + llama-server.

Estructura en el pendrive:
  OMNI_AI/rag/documentos/             -> Suelta aquí tus .md, .txt, .pdf, .docx, código, etc.
  OMNI_AI/rag/vectordb/omni_rag.sqlite -> Base de datos vectorial persistente (chunks + float32)
"""

import argparse
import hashlib
import json
import math
import os
import re
import shutil
import sqlite3
import struct
import subprocess
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
import zipfile
import zlib
from pathlib import Path

TEXT_EXTS = {
    ".txt", ".md", ".markdown", ".rst", ".csv", ".tsv", ".json", ".yaml", ".yml",
    ".toml", ".ini", ".cfg", ".conf", ".env", ".log", ".html", ".htm", ".xml",
    ".py", ".js", ".ts", ".jsx", ".tsx", ".sh", ".bash", ".zsh", ".bat", ".ps1",
    ".c", ".h", ".cpp", ".hpp", ".go", ".rs", ".java", ".kt", ".rb", ".php",
    ".sql", ".dockerfile", ".tex", ".org"
}


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(65536), b""):
            h.update(block)
    return h.hexdigest()


def extract_docx(path: Path) -> str:
    try:
        with zipfile.ZipFile(path) as zf:
            xml_bytes = zf.read("word/document.xml")
        root = ET.fromstring(xml_bytes)
        paragraphs = []
        for p in root.iter():
            if p.tag.endswith("}p"):
                texts = [t.text for t in p.iter() if t.tag.endswith("}t") and t.text]
                if texts:
                    paragraphs.append("".join(texts))
        return "\n".join(paragraphs)
    except Exception as e:
        print(f"  [AVISO] No se pudo leer DOCX {path.name}: {e}", file=sys.stderr)
        return ""


def extract_pdf(path: Path) -> str:
    # 1. Usar pdftotext si está disponible (rápido y preciso en Linux/macOS/Windows)
    if shutil.which("pdftotext"):
        try:
            res = subprocess.run(
                ["pdftotext", "-enc", "UTF-8", str(path), "-"],
                capture_output=True, text=True, timeout=60, check=False
            )
            if res.returncode == 0 and res.stdout.strip():
                return res.stdout
        except Exception:
            pass

    # 2. Intentar pypdf / fitz si el host los tiene instalados
    for mod in ("pypdf", "PyPDF2"):
        try:
            m = __import__(mod)
            reader = m.PdfReader(str(path))
            return "\n".join((page.extract_text() or "") for page in reader.pages)
        except Exception:
            pass

    # 3. Extractor ligero integrado en stdlib (streams FlateDecode + texto PDF)
    try:
        raw = path.read_bytes()
        chunks = []
        for match in re.finditer(rb"stream\r?\n(.*?)\r?\nendstream", raw, re.DOTALL):
            stream = match.group(1)
            try:
                data = zlib.decompress(stream)
            except Exception:
                data = stream
            # Extraer literales (...) dentro de bloques BT..ET
            for txt in re.findall(rb"\(([^()\\]*(?:\\.[^()\\]*)*)\)", data):
                try:
                    decoded = txt.decode("latin-1")
                    decoded = decoded.replace(r"\n", "\n").replace(r"\r", " ").replace(r"\t", " ")
                    decoded = re.sub(r"\\([()\\])", r"\1", decoded)
                    if any(c.isalnum() for c in decoded):
                        chunks.append(decoded)
                except Exception:
                    continue
        extracted = " ".join(chunks)
        extracted = re.sub(r"\s+", " ", extracted).strip()
        if not extracted:
            print(f"  [AVISO] PDF {path.name} puede ser escaneado/comprimido; instala 'pdftotext' o usa el Chat Visión OCR.", file=sys.stderr)
        return extracted
    except Exception as e:
        print(f"  [AVISO] Error extrayendo PDF {path.name}: {e}", file=sys.stderr)
        return ""


def extract_xlsx_or_pptx_zip(path: Path, inner_prefix: str) -> str:
    try:
        out: list[str] = []
        with zipfile.ZipFile(path) as zf:
            names = sorted(n for n in zf.namelist() if n.startswith(inner_prefix) and n.endswith(".xml"))
            for name in names:
                root = ET.fromstring(zf.read(name))
                texts = [el.text.strip() for el in root.iter() if el.text and el.text.strip()]
                if texts:
                    out.append(" ".join(texts))
        return "\n\n".join(out)
    except Exception:
        return ""


def read_document(path: Path) -> str:
    ext = path.suffix.lower()
    if ext == ".docx":
        return extract_docx(path)
    if ext == ".pdf":
        return extract_pdf(path)
    if ext == ".xlsx":
        return extract_xlsx_or_pptx_zip(path, "xl/sharedStrings") or extract_xlsx_or_pptx_zip(path, "xl/worksheets/")
    if ext == ".pptx":
        return extract_xlsx_or_pptx_zip(path, "ppt/slides/slide")
    if ext in TEXT_EXTS or path.stat().st_size < 2_000_000:
        try:
            return path.read_text(encoding="utf-8", errors="ignore")
        except Exception:
            return ""
    return ""


def chunk_text(text: str, chunk_size: int = 850, overlap: int = 150) -> list[str]:
    text = re.sub(r"\r\n?", "\n", text).strip()
    if not text:
        return []
    paragraphs = re.split(r"\n{2,}", text)
    chunks = []
    buf = ""
    for para in paragraphs:
        para = para.strip()
        if not para:
            continue
        if len(buf) + len(para) + 2 <= chunk_size:
            buf = f"{buf}\n\n{para}" if buf else para
        else:
            if buf:
                chunks.append(buf)
            if len(para) <= chunk_size:
                buf = para
            else:
                # Dividir párrafo muy largo con solapamiento
                start = 0
                step = max(1, chunk_size - overlap)
                while start < len(para):
                    piece = para[start:start + chunk_size].strip()
                    if piece:
                        chunks.append(piece)
                    start += step
                buf = ""
    if buf:
        chunks.append(buf)
    return chunks


def normalize_vec(vec: list[float]) -> list[float]:
    norm = math.sqrt(sum(x * x for x in vec))
    if norm == 0.0:
        return vec
    return [x / norm for x in vec]


def pack_vec(vec: list[float]) -> bytes:
    return struct.pack(f"<{len(vec)}f", *vec)


def unpack_vec(blob: bytes) -> tuple[float, ...]:
    n = len(blob) // 4
    return struct.unpack(f"<{n}f", blob)


def get_embeddings(texts: list[str], embed_url: str, model: str = "active-usb-model") -> list[list[float]]:
    payload = json.dumps({"model": model, "input": texts}).encode("utf-8")
    req = urllib.request.Request(
        f"{embed_url.rstrip('/')}/v1/embeddings",
        data=payload,
        headers={"Content-Type": "application/json", "Authorization": "Bearer sk-omni-local-airgapped"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=180) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    items = sorted(data["data"], key=lambda x: x["index"])
    return [normalize_vec(it["embedding"]) for it in items]


def init_db(db_path: Path) -> sqlite3.Connection:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(db_path))
    conn.execute("PRAGMA journal_mode=DELETE;")  # Seguro para ExFAT USB
    conn.execute("PRAGMA synchronous=FULL;")
    conn.execute("""
        CREATE TABLE IF NOT EXISTS documents (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            rel_path TEXT UNIQUE NOT NULL,
            sha256 TEXT NOT NULL,
            size_bytes INTEGER NOT NULL,
            chunk_count INTEGER NOT NULL,
            indexed_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )
    """)
    conn.execute("""
        CREATE TABLE IF NOT EXISTS chunks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            doc_id INTEGER NOT NULL,
            chunk_index INTEGER NOT NULL,
            content TEXT NOT NULL,
            dim INTEGER NOT NULL,
            embedding BLOB NOT NULL,
            FOREIGN KEY(doc_id) REFERENCES documents(id) ON DELETE CASCADE
        )
    """)
    conn.execute("CREATE INDEX IF NOT EXISTS idx_chunks_doc ON chunks(doc_id)")
    conn.commit()
    return conn


def index_documents(docs_dir: Path, db_path: Path, embed_url: str) -> None:
    docs_dir.mkdir(parents=True, exist_ok=True)
    conn = init_db(db_path)
    existing = {row[0]: (row[1], row[2]) for row in conn.execute("SELECT rel_path, id, sha256 FROM documents")}

    found_paths = set()
    all_files = sorted(
        p for p in docs_dir.rglob("*")
        if p.is_file() and not p.name.startswith(".") and p.stat().st_size > 0
    )

    added, skipped, removed = 0, 0, 0
    for path in all_files:
        rel = str(path.relative_to(docs_dir)).replace("\\", "/")
        found_paths.add(rel)
        fhash = sha256_file(path)

        if rel in existing and existing[rel][1] == fhash:
            skipped += 1
            continue

        print(f"  [INDEX] Procesando: {rel} ...", flush=True)
        text = read_document(path)
        chunks = chunk_text(text)
        if not chunks:
            print(f"  [OMITIDO] Sin texto extraíble: {rel}")
            continue

        # Calcular embeddings en lotes de 16
        vectors = []
        for i in range(0, len(chunks), 16):
            batch = chunks[i:i + 16]
            vectors.extend(get_embeddings(batch, embed_url))

        if rel in existing:
            old_id = existing[rel][0]
            conn.execute("DELETE FROM chunks WHERE doc_id = ?", (old_id,))
            conn.execute("DELETE FROM documents WHERE id = ?", (old_id,))

        cur = conn.execute(
            "INSERT INTO documents (rel_path, sha256, size_bytes, chunk_count) VALUES (?, ?, ?, ?)",
            (rel, fhash, path.stat().st_size, len(chunks))
        )
        doc_id = cur.lastrowid
        conn.executemany(
            "INSERT INTO chunks (doc_id, chunk_index, content, dim, embedding) VALUES (?, ?, ?, ?, ?)",
            [(doc_id, idx, ch, len(vec), pack_vec(vec)) for idx, (ch, vec) in enumerate(zip(chunks, vectors))]
        )
        conn.commit()
        added += 1
        print(f"  [OK] {rel} -> {len(chunks)} fragmentos vectorizados (dim={len(vectors[0])})")

    # Eliminar de la base de datos archivos borrados de la carpeta documentos/
    for rel, (old_id, _) in existing.items():
        if rel not in found_paths:
            conn.execute("DELETE FROM chunks WHERE doc_id = ?", (old_id,))
            conn.execute("DELETE FROM documents WHERE id = ?", (old_id,))
            conn.commit()
            removed += 1
            print(f"  [CLEAN] Eliminado de la BD vectorial: {rel}")

    total_docs = conn.execute("SELECT COUNT(*) FROM documents").fetchone()[0]
    total_chunks = conn.execute("SELECT COUNT(*) FROM chunks").fetchone()[0]
    conn.close()
    print(f"\n[RAG BD] Sincronización completa: +{added} indexados, {skipped} sin cambios, -{removed} borrados.")
    print(f"[RAG BD] Total en {db_path}: {total_docs} documentos, {total_chunks} vectores.\n")


def _query_single_db_hybrid(
    query: str,
    db_path: Path,
    qvec: list[float] | None,
    top_k: int = 15,
    rrf_k: int = 60,
) -> list[tuple[float, str, int, str]]:
    if not db_path.exists():
        return []
    conn = sqlite3.connect(str(db_path))
    # Soporta tanto esquema OMNI-AI (`rel_path`) como esquema exportado NEXUS (`source_key`)
    cols = {r[1] for r in conn.execute("PRAGMA table_info(documents)").fetchall()}
    path_col = "rel_path" if "rel_path" in cols else "source_key"
    rows = conn.execute(
        f"""
        SELECT c.id, d.{path_col}, c.chunk_index, c.content, c.dim, c.embedding
        FROM chunks c
        JOIN documents d ON d.id = c.doc_id
        """
    ).fetchall()
    conn.close()

    terms = [t.lower() for t in re.findall(r"[A-Za-z0-9áéíóúÁÉÍÓÚñÑ_]{2,}", query) if len(t) >= 2]
    lex_scored: list[tuple[float, int]] = []
    vec_scored: list[tuple[float, int]] = []
    lookup: dict[int, tuple[str, int, str]] = {}

    for cid, rel_path, idx, content, dim, blob in rows:
        lookup[int(cid)] = (str(rel_path), int(idx), str(content))
        low = str(content).lower()
        if terms:
            hits = sum(1 + min(low.count(t), 4) * 0.25 for t in terms if t in low)
            if hits > 0:
                lex_scored.append((hits / math.sqrt(max(len(low), 200)), int(cid)))
        if qvec and blob and int(dim or 0) == len(qvec):
            vec = unpack_vec(blob)
            sim = sum(a * b for a, b in zip(qvec, vec))
            if sim > 0.12:
                vec_scored.append((sim, int(cid)))

    lex_scored.sort(key=lambda x: x[0], reverse=True)
    vec_scored.sort(key=lambda x: x[0], reverse=True)
    lex_rank = {cid: pos for pos, (_, cid) in enumerate(lex_scored[:top_k], 1)}
    vec_rank = {cid: pos for pos, (_, cid) in enumerate(vec_scored[:top_k], 1)}

    fused: list[tuple[float, str, int, str]] = []
    for cid in set(lex_rank) | set(vec_rank):
        rrf = 0.0
        if cid in vec_rank:
            rrf += 1.0 / (rrf_k + vec_rank[cid])
        if cid in lex_rank:
            rrf += 1.0 / (rrf_k + lex_rank[cid])
        rel_path, idx, content = lookup[cid]
        fused.append((rrf, rel_path, idx, content))
    fused.sort(key=lambda x: x[0], reverse=True)
    return fused[:top_k]


def vector_search(
    query: str,
    db_path: Path,
    embed_url: str,
    top_k: int = 5,
    extra_db: Path | None = None,
    rerank_url: str = "",
) -> list[tuple[float, str, int, str]]:
    try:
        qvec = get_embeddings([query], embed_url)[0]
    except Exception:
        qvec = None

    merged = _query_single_db_hybrid(query, db_path, qvec, top_k=15)
    if extra_db and extra_db.exists():
        merged.extend(_query_single_db_hybrid(query, extra_db, qvec, top_k=15))
    merged.sort(key=lambda x: x[0], reverse=True)
    candidates = merged[:15]

    if rerank_url and len(candidates) > 1:
        try:
            payload = json.dumps(
                {"query": query, "documents": [c[3] for c in candidates], "top_n": top_k}
            ).encode("utf-8")
            req = urllib.request.Request(
                f"{rerank_url.rstrip('/')}/v1/rerank",
                data=payload,
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=8) as resp:
                ranked = json.loads(resp.read().decode("utf-8")).get("results", [])
            reordered = [
                (float(item.get("relevance_score", 0.0)), candidates[int(item["index"])][1], candidates[int(item["index"])][2], candidates[int(item["index"])][3])
                for item in sorted(ranked, key=lambda r: r.get("relevance_score", 0.0), reverse=True)
                if 0 <= int(item["index"]) < len(candidates)
            ]
            if reordered:
                return reordered[:top_k]
        except Exception:
            pass

    return candidates[:top_k]


def ask_llm_stream(question: str, hits: list[tuple[float, str, int, str]], llm_url: str) -> str:
    context_blocks = []
    for i, (score, rel_path, idx, content) in enumerate(hits, 1):
        context_blocks.append(f"[Fuente {i} | archivo: {rel_path} | fragmento #{idx+1} | relevancia: {score:.2f}]\n{content}")
    context_str = "\n\n---\n\n".join(context_blocks)

    system_prompt = (
        "Eres un asistente técnico experto 100% offline con acceso a la base documental local del usuario (RAG). "
        "Responde en el mismo idioma que la pregunta basándote prioritariamente en las FUENTES proporcionadas. "
        "Cita siempre los archivos fuente entre corchetes (ej. [archivo.md]). "
        "Si la respuesta no aparece en las fuentes, indícalo claramente antes de aportar conocimiento general."
    )
    user_prompt = f"FUENTES RECUPERADAS DE LA BASE VECTORIAL:\n\n{context_str}\n\nPREGUNTA DEL USUARIO:\n{question}"

    payload = json.dumps({
        "model": "active-usb-model",
        "stream": True,
        "temperature": 0.3,
        "messages": [
            {"role": "system", "content": system_prompt},
            {"role": "user", "content": user_prompt},
        ],
    }).encode("utf-8")

    req = urllib.request.Request(
        f"{llm_url.rstrip('/')}/v1/chat/completions",
        data=payload,
        headers={"Content-Type": "application/json", "Authorization": "Bearer sk-omni-local-airgapped"},
        method="POST",
    )
    full = []
    with urllib.request.urlopen(req, timeout=300) as resp:
        for raw_line in resp:
            line = raw_line.decode("utf-8", errors="ignore").strip()
            if not line.startswith("data:"):
                continue
            data_str = line[5:].strip()
            if data_str == "[DONE]":
                break
            try:
                obj = json.loads(data_str)
                delta = obj["choices"][0].get("delta", {}).get("content", "")
                if delta:
                    print(delta, end="", flush=True)
                    full.append(delta)
            except Exception:
                continue
    print("\n")
    return "".join(full)


def show_stats(db_path: Path) -> None:
    if not db_path.exists():
        print(f"[RAG BD] Aún no existe base de datos en {db_path}")
        return
    conn = sqlite3.connect(str(db_path))
    docs = conn.execute("SELECT rel_path, chunk_count, size_bytes, indexed_at FROM documents ORDER BY rel_path").fetchall()
    conn.close()
    print(f"\n=== Base de Datos Vectorial: {db_path} ({len(docs)} documentos) ===")
    for rel, cnt, sz, ts in docs:
        print(f"  • {rel:45s} | {cnt:4d} vectores | {sz/1024:7.1f} KB | {ts}")
    print("")


def main() -> None:
    parser = argparse.ArgumentParser(description="OMNI-AI Local Vector RAG Engine")
    parser.add_argument("--docs", required=True, help="Carpeta con documentos fuente")
    parser.add_argument("--db", required=True, help="Ruta del archivo SQLite vectorial")
    parser.add_argument("--extra-db", default="", help="Ruta opcional a paquete NEXUS descifrado en RAM")
    parser.add_argument("--rerank-url", default="", help="URL opcional servidor reranker Cross-Encoder (/v1/rerank)")
    parser.add_argument("--embed-url", default="http://127.0.0.1:8088", help="URL servidor embeddings BGE-M3")
    parser.add_argument("--llm-url", default="http://127.0.0.1:8080", help="URL servidor LLM local")
    parser.add_argument("--top-k", type=int, default=5, help="Número de fragmentos a recuperar")
    parser.add_argument("--index", action="store_true", help="Indexar/sincronizar documentos")
    parser.add_argument("--stats", action="store_true", help="Mostrar estadísticas de la BD vectorial")
    parser.add_argument("--search", type=str, help="Solo búsqueda vectorial sin LLM")
    parser.add_argument("--query", type=str, help="Consulta RAG única")
    parser.add_argument("--chat", action="store_true", help="Sesión interactiva de chat RAG")
    args = parser.parse_args()

    docs_dir = Path(args.docs)
    db_path = Path(args.db)
    extra_db = Path(args.extra_db) if args.extra_db else None

    if args.stats:
        show_stats(db_path)
        return

    if args.index:
        index_documents(docs_dir, db_path, args.embed_url)

    if args.search:
        hits = vector_search(args.search, db_path, args.embed_url, args.top_k, extra_db=extra_db, rerank_url=args.rerank_url)
        for i, (score, rel, idx, content) in enumerate(hits, 1):
            print(f"\n[{i}] {rel} (fragmento #{idx+1} | rrf={score:.4f})\n{content[:500]}")
        return

    if args.query:
        hits = vector_search(args.query, db_path, args.embed_url, args.top_k, extra_db=extra_db, rerank_url=args.rerank_url)
        if not hits:
            print("[RAG] No hay vectores en la base de datos. Añade archivos a rag/documentos/ y reindexa.")
            return
        print("\nFuentes encontradas:")
        for i, (score, rel, idx, _) in enumerate(hits, 1):
            print(f"  [{i}] {rel} (#{idx+1}, similitud {score:.2f})")
        print("\nRespuesta:\n")
        ask_llm_stream(args.query, hits, args.llm_url)
        return

    if args.chat:
        print("==============================================================================")
        print("  OMNI-AI RAG LOCAL — Consulta tus documentos con citas (100% Offline)")
        print(f"  Documentos: {docs_dir}")
        print(f"  Vector DB:  {db_path}")
        print("  Comandos:   /reindex (indexar nuevos) | /stats | /search <texto> | /exit")
        print("==============================================================================\n")
        while True:
            try:
                q = input("RAG> ").strip()
            except (EOFError, KeyboardInterrupt):
                print("")
                break
            if not q:
                continue
            if q.lower() in ("/exit", "/quit", "salir", "exit"):
                break
            if q.lower() == "/reindex":
                index_documents(docs_dir, db_path, args.embed_url)
                continue
            if q.lower() == "/stats":
                show_stats(db_path)
                continue
            if q.lower().startswith("/search "):
                term = q[8:].strip()
                hits = vector_search(term, db_path, args.embed_url, args.top_k)
                for i, (score, rel, idx, content) in enumerate(hits, 1):
                    print(f"\n  [{i}] {rel} (#{idx+1} | similitud={score:.3f})\n  {content[:350].replace(chr(10), ' ')}")
                print("")
                continue

            hits = vector_search(q, db_path, args.embed_url, args.top_k)
            if not hits:
                print("[RAG] La base vectorial está vacía. Copia archivos a rag/documentos/ y escribe /reindex.\n")
                continue
            print("\nFuentes consultadas:")
            for i, (score, rel, idx, _) in enumerate(hits, 1):
                print(f"  [{i}] {rel} (#{idx+1} | similitud {score:.2f})")
            print("")
            if args.llm_url and args.llm_url.lower() != "none":
                try:
                    ask_llm_stream(q, hits, args.llm_url)
                except Exception as e:
                    print(f"[ERROR LLM] {e}\n")
            else:
                for i, (score, rel, idx, content) in enumerate(hits, 1):
                    print(f"--- [{i}] {rel} ---\n{content}\n")


if __name__ == "__main__":
    main()
