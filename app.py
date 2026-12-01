"""LearnToRecall: upload a textbook PDF, chat with it, and get flashcards. Fully local.

python app.py  →  http://localhost:8000
"""
import tempfile
from pathlib import Path

import uvicorn
from fastapi import FastAPI, HTTPException, UploadFile
from fastapi.responses import FileResponse
from pydantic import BaseModel
from sentence_transformers import SentenceTransformer

from ltr import llm
from ltr.pipeline import EMBED_MODEL, Index, chunk, read_pdf

app = FastAPI(title="LearnToRecall")
embedder = SentenceTransformer(EMBED_MODEL)
state: dict = {}  # one document at a time: {"name", "pages", "index"}


@app.get("/")
def home():
    return FileResponse(Path(__file__).with_name("index.html"))


@app.post("/upload")
async def upload(file: UploadFile):
    with tempfile.NamedTemporaryFile(suffix=".pdf") as f:
        f.write(await file.read())
        f.flush()
        pages = read_pdf(f.name)
    chunks = chunk(pages)
    if not chunks:
        raise HTTPException(422, "No readable text in this PDF (scanned pages need OCR first).")
    state.update(name=file.filename, pages=dict(pages), index=Index(chunks, embedder))
    return {"name": file.filename, "pages": len(pages), "chunks": len(chunks)}


class Ask(BaseModel):
    question: str


@app.post("/chat")
def chat(body: Ask):
    if "index" not in state:
        raise HTTPException(400, "Upload a PDF first.")
    hits = state["index"].search(body.question, k=4)
    return {"answer": llm.answer(body.question, hits),
            "sources": [{"page": c.page, "text": c.text} for c in hits]}


class Pages(BaseModel):
    start: int
    end: int
    per_page: int = 3


@app.post("/flashcards")
def flashcards(body: Pages):
    if "pages" not in state:
        raise HTTPException(400, "Upload a PDF first.")
    pages = range(max(1, body.start), min(body.end, body.start + 9) + 1)  # at most 10 pages per request
    return [card for p in pages if state["pages"].get(p) for card in llm.flashcards(p, state["pages"][p], body.per_page)]


if __name__ == "__main__":
    uvicorn.run(app, port=8000)
