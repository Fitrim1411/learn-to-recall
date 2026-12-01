"""Which retriever finds the right textbook page? Hit@4 = the page is among the 4 chunks the LLM reads.

python benchmark/retrieval.py path/to/IPS_BS_KLS_VII_Rev.pdf  →  prints and writes benchmark/results.md
"""
import json
import sys
from pathlib import Path

from sentence_transformers import SentenceTransformer

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ltr.pipeline import EMBED_MODEL, Index, chunk, read_pdf

HERE = Path(__file__).parent
qs = [q for q in json.loads((HERE / "questions.json").read_text()) if q["kept"]]
chunks = chunk(read_pdf(sys.argv[1]))
english = Index(chunks, SentenceTransformer("sentence-transformers/all-MiniLM-L6-v2"))
multi = Index(chunks, SentenceTransformer(EMBED_MODEL))

configs = [
    ("BM25 only", multi, "bm25"),
    ("Dense, English MiniLM (v1)", english, "dense"),
    ("Hybrid RRF, English MiniLM (v1)", english, "hybrid"),
    ("Dense, multilingual MiniLM", multi, "dense"),
    ("**Hybrid RRF, multilingual MiniLM (v2)**", multi, "hybrid"),
]
rows = [f"| Retriever | Hit@4 | MRR@10 |", "|---|---|---|"]
for name, index, mode in configs:
    hits, rr = 0, 0.0
    for q in qs:
        pages = [c.page for c in index.search(q["question"], k=10, mode=mode)]
        hits += q["page"] in pages[:4]
        rr += 1 / (pages.index(q["page"]) + 1) if q["page"] in pages else 0
    rows.append(f"| {name} | {hits / len(qs):.0%} | {rr / len(qs):.2f} |")
report = "\n".join(rows) + f"\n\n{len(qs)} hand-checked questions, {len(chunks)} chunks from a 280-page textbook.\n"
print(report)
(HERE / "results.md").write_text(report)
