"""End-to-end grounding check with Gemma 3 4B and the v2 retriever.

- In scope (70 questions): does the answer cite the page the question was written from?
- Out of scope (15 questions the textbook doesn't cover): does it refuse instead of answering from memory?

python benchmark/answers.py path/to/IPS_BS_KLS_VII_Rev.pdf  →  appends to benchmark/results.md
"""
import json
import re
import sys
from pathlib import Path

from sentence_transformers import SentenceTransformer

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ltr import llm
from ltr.pipeline import EMBED_MODEL, Index, chunk, read_pdf

OUT_OF_SCOPE = [
    "Siapa presiden pertama Amerika Serikat?", "Berapa rumus luas lingkaran?", "Apa bunyi hukum Newton pertama?",
    "Bagaimana cara kerja fotosintesis pada tumbuhan?", "Siapa juara Piala Dunia 2022?", "Apa ibu kota Kanada?",
    "Bagaimana cara membuat variabel di Python?", "Berapa titik didih air dalam Fahrenheit?",
    "Siapa penemu bola lampu?", "Apa itu mitokondria?", "Bagaimana cara menghitung kecepatan rata-rata?",
    "Apa nama planet terbesar di tata surya?", "Siapa penulis novel Harry Potter?",
    "Apa rumus kimia air?", "Bagaimana cara kerja jantung manusia?",
]
REFUSAL = "tidak membahas"

HERE = Path(__file__).parent
qs = [q for q in json.loads((HERE / "questions.json").read_text()) if q["kept"]]
index = Index(chunk(read_pdf(sys.argv[1])), SentenceTransformer(EMBED_MODEL))

cited = refused_wrongly = 0
for q in qs:
    a = llm.answer(q["question"], index.search(q["question"]))
    pages = {int(p) for p in re.findall(r"Halaman (\d+)", a)}
    cited += q["page"] in pages
    refused_wrongly += REFUSAL in a.lower()
refused = sum(REFUSAL in llm.answer(q, index.search(q)).lower() for q in OUT_OF_SCOPE)

report = (f"\n| Grounding (Gemma 3 4B, v2 retriever) | Result |\n|---|---|\n"
          f"| Answer cites the source page | {cited}/{len(qs)} ({cited / len(qs):.0%}) |\n"
          f"| Refuses an answerable question | {refused_wrongly}/{len(qs)} |\n"
          f"| Refuses an out-of-scope question | {refused}/{len(OUT_OF_SCOPE)} ({refused / len(OUT_OF_SCOPE):.0%}) |\n")
print(report)
with open(HERE / "results.md", "a") as f:
    f.write(report)
