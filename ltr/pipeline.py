"""PDF → sentence-window chunks → hybrid index (BM25 + multilingual embeddings, fused with RRF).

Everything runs locally. One textbook is a few thousand chunks, so a numpy matrix is the vector store.
"""
import re
from dataclasses import dataclass

import fitz  # PyMuPDF
import numpy as np
from rank_bm25 import BM25Okapi

EMBED_MODEL = "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2"  # chosen by benchmark/retrieval.py
_SENT = re.compile(r"(?<=[.!?])\s+")
_WORD = re.compile(r"\w+")


@dataclass
class Chunk:
    page: int
    text: str


def read_pdf(path: str) -> list[tuple[int, str]]:
    with fitz.open(path) as doc:
        return [(i + 1, " ".join(p.get_text().split())) for i, p in enumerate(doc)]


def chunk(pages: list[tuple[int, str]], window: int = 3, overlap: int = 1) -> list[Chunk]:
    """Sliding window of 3 sentences, 1 shared with the next, per page (so every chunk cites one page)."""
    out = []
    for page, text in pages:
        sents = [s for s in _SENT.split(text) if len(s) > 20]
        for i in range(0, max(len(sents) - overlap, 1), window - overlap):
            body = " ".join(sents[i:i + window])
            if len(body) > 80:
                out.append(Chunk(page, body))
    return out


def tokens(text: str) -> list[str]:
    return _WORD.findall(text.lower())


class Index:
    def __init__(self, chunks: list[Chunk], embedder=None):
        self.chunks = chunks
        self.bm25 = BM25Okapi([tokens(c.text) for c in chunks])
        self.embedder = embedder
        if embedder is not None:
            self.vecs = embedder.encode([c.text for c in chunks], normalize_embeddings=True, batch_size=64)

    def bm25_rank(self, query: str, n: int) -> list[int]:
        return list(np.argsort(-self.bm25.get_scores(tokens(query)))[:n])

    def dense_rank(self, query: str, n: int) -> list[int]:
        q = self.embedder.encode(query, normalize_embeddings=True)
        return list(np.argsort(-(self.vecs @ q))[:n])

    def search(self, query: str, k: int = 4, mode: str = "hybrid") -> list[Chunk]:
        if mode == "bm25":
            ids = self.bm25_rank(query, k)
        elif mode == "dense":
            ids = self.dense_rank(query, k)
        else:  # Reciprocal Rank Fusion, k=60 as in Cormack et al. (2009)
            score: dict[int, float] = {}
            for ranking in (self.bm25_rank(query, 50), self.dense_rank(query, 50)):
                for r, i in enumerate(ranking):
                    score[i] = score.get(i, 0) + 1 / (60 + r)
            ids = sorted(score, key=score.get, reverse=True)[:k]
        return [self.chunks[i] for i in ids]
