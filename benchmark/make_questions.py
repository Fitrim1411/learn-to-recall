"""Build the retrieval test set: one student-style question per sampled textbook chunk.

python benchmark/make_questions.py path/to/IPS_BS_KLS_VII_Rev.pdf   (needs `ollama pull qwen3:8b`)

Questions are paraphrased on purpose so they can't be found by copying words from the page.
Every question was then read by hand; see questions.json ("kept": false = dropped and why).
"""
import json
import random
import sys
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ltr.pipeline import chunk, read_pdf

PROMPT = """Kamu membuat soal untuk siswa SMP dari potongan buku pelajaran IPS di bawah.
Tulis SATU pertanyaan dalam Bahasa Indonesia yang jawabannya ada di potongan ini.
Aturan: pertanyaan harus spesifik (bukan "apa isi teks ini"), boleh dijawab tanpa melihat gambar,
dan gunakan kata-katamu sendiri: jangan menyalin frasa lebih dari 3 kata dari teks.
Balas hanya dengan pertanyaannya.

Potongan buku (halaman {page}):
{text}"""


def ask(prompt: str) -> str:
    body = json.dumps({"model": "qwen3:8b", "prompt": prompt, "stream": False, "think": False,
                       "options": {"temperature": 0.3}}).encode()
    req = urllib.request.Request("http://localhost:11434/api/generate", body, {"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req, timeout=300))["response"].strip()


chunks = [c for c in chunk(read_pdf(sys.argv[1])) if len(c.text) > 250 and sum(ch.isalpha() for ch in c.text) / len(c.text) > 0.75]
random.seed(7)
sample = random.sample(chunks, 80)
out = []
for i, c in enumerate(sample):
    out.append({"id": i + 1, "question": ask(PROMPT.format(page=c.page, text=c.text)), "page": c.page, "source": c.text})
    print(f"{i + 1:>2} p{c.page:<4} {out[-1]['question']}")
Path(__file__).with_name("questions.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
