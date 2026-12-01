"""Gemma 3 4B on Apple Silicon (MLX): grounded answers with page citations, and flashcards."""
import json
import re
from concurrent.futures import ThreadPoolExecutor

from mlx_lm import generate, load

from .pipeline import Chunk

MODEL = "mlx-community/gemma-3-4b-it-8bit"
_model, _tok = None, None
# MLX's Metal streams are per-thread: loading on one thread and generating on another crashes the GPU.
# Every call goes through this single worker, so chat and background flashcard jobs share one thread.
_worker = ThreadPoolExecutor(max_workers=1)


def _generate(prompt: str, max_tokens: int) -> str:
    global _model, _tok
    if _model is None:
        _model, _tok = load(MODEL)
    text = _tok.apply_chat_template([{"role": "user", "content": prompt}], tokenize=False, add_generation_prompt=True)
    return generate(_model, _tok, prompt=text, max_tokens=max_tokens).strip()


def _run(prompt: str, max_tokens: int) -> str:
    return _worker.submit(_generate, prompt, max_tokens).result()


def answer(question: str, chunks: list[Chunk]) -> str:
    context = "\n\n".join(f"[Halaman {c.page}] {c.text}" for c in chunks)
    return _run(
        "Kamu asisten belajar untuk siswa SMP. Jawab HANYA dari kutipan buku di bawah.\n"
        "- Jika kutipan tidak memuat jawabannya, tulis persis: \"Materi ini tidak membahasnya.\"\n"
        "- Jangan menambah fakta dari pengetahuanmu sendiri.\n"
        "- Tulis (Halaman X) di akhir kalimat yang memakai halaman itu.\n"
        "- Langsung ke jawaban, 2–5 kalimat, Bahasa Indonesia.\n\n"
        f"KUTIPAN BUKU:\n{context}\n\nPERTANYAAN: {question}",
        max_tokens=320,
    )


def flashcards(page: int, text: str, n: int = 3) -> list[dict]:
    out = _run(
        f"Buat {n} kartu belajar (flashcard) dari halaman buku pelajaran di bawah untuk siswa SMP.\n"
        "Setiap kartu menguji pemahaman satu konsep penting; jawaban singkat (maks. 2 kalimat) dan ada di teks.\n"
        'Balas HANYA dengan JSON: [{"q": "...", "a": "..."}]\n\n'
        f"HALAMAN {page}:\n{text[:3500]}",
        max_tokens=600,
    )
    match = re.search(r"\[.*\]", out, re.S)
    try:
        cards = json.loads(match.group(0)) if match else []
    except json.JSONDecodeError:
        return []
    return [{"q": c["q"], "a": c["a"], "page": page} for c in cards if isinstance(c, dict) and c.get("q") and c.get("a")]
