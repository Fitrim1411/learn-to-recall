"""LearnToRecall backend: upload a textbook PDF, chat with it, and get flashcards. Fully local.

python app.py  →  http://localhost:8000 (web UI), also serves the native macOS app in mac-app/.
"""
import tempfile
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

import uvicorn
from fastapi import BackgroundTasks, FastAPI, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
from pydantic import BaseModel
from sentence_transformers import SentenceTransformer

from ltr import llm
from ltr.pipeline import EMBED_MODEL, Index, chunk, read_pdf

app = FastAPI(title="LearnToRecall")
embedder = SentenceTransformer(EMBED_MODEL)
state: dict = {}  # one document at a time: {"name", "pages", "index"}
tasks: dict = {}  # flashcard jobs for the macOS app: task_id → {"progress", "deck"}


async def load(file: UploadFile) -> dict:
    with tempfile.NamedTemporaryFile(suffix=".pdf") as f:
        f.write(await file.read())
        f.flush()
        pages = read_pdf(f.name)
    chunks = chunk(pages)
    if not chunks:
        raise HTTPException(422, "No readable text in this PDF (scanned pages need OCR first).")
    state.update(name=file.filename, pages=dict(pages), index=Index(chunks, embedder))
    return {"name": file.filename, "pages": len(pages), "chunks": len(chunks)}


def ask(question: str) -> dict:
    if "index" not in state:
        raise HTTPException(400, "Upload a PDF first.")
    hits = state["index"].search(question, k=4)
    return {"answer": llm.answer(question, hits), "sources": [{"page": c.page, "text": c.text} for c in hits]}


# ── Web UI ───────────────────────────────────────────────────────────────────

@app.get("/")
def home():
    return FileResponse(Path(__file__).with_name("index.html"))


@app.post("/upload")
async def upload(file: UploadFile):
    return await load(file)


class Ask(BaseModel):
    question: str


@app.post("/chat")
def chat(body: Ask):
    return ask(body.question)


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


# ── macOS app (mac-app/) ─────────────────────────────────────────────────────

@app.get("/health")
def health():
    return {"status": "ok"}


def build_deck(task_id: str, pages: list[int], per_page: int):
    t = tasks[task_id]
    for n, p in enumerate(pages, 1):
        for c in llm.flashcards(p, state["pages"].get(p, ""), per_page):
            t["deck"]["cards"].append({"id": str(uuid.uuid4()), "q": c["q"], "a": c["a"], "source_page": p, "is_done": False})
        t["progress"].update(current_page=n, cards_generated=len(t["deck"]["cards"]))
    t["progress"]["status"] = "done"


@app.post("/flashcard/generate")
async def generate(background: BackgroundTasks, file: UploadFile, page_start: int = Form(1), page_end: int = Form(10),
                   cards_per_page: int = Form(3), language: str = Form("id")):
    await load(file)  # also indexes the book, so the chat tab can answer from it
    pages = list(range(max(1, page_start), min(page_end, len(state["pages"])) + 1))
    task_id = str(uuid.uuid4())
    tasks[task_id] = {
        "progress": {"task_id": task_id, "status": "processing", "current_page": 0, "total_pages": len(pages),
                     "cards_generated": 0, "error_message": None},
        "deck": {"deck_id": task_id, "title": Path(file.filename).stem, "source_pdf": file.filename, "language": language,
                 "page_start": page_start, "page_end": page_end, "cards_per_page": cards_per_page,
                 "model_used": llm.MODEL.split("/")[-1], "created_at": datetime.now(timezone.utc).isoformat(), "cards": []},
    }
    background.add_task(build_deck, task_id, pages, cards_per_page)
    return {"task_id": task_id}


@app.get("/flashcard/progress/{task_id}")
def progress(task_id: str):
    return tasks[task_id]["progress"]


@app.get("/flashcard/deck/{task_id}")
def deck(task_id: str):
    return tasks[task_id]["deck"]


class ChatbotMessage(BaseModel):
    message: str
    history: list[dict] = []
    deck_id: Optional[str] = None


@app.post("/chatbot/send")
def chatbot(body: ChatbotMessage):
    r = ask(body.message)
    return {"answer": r["answer"], "citations": [s["page"] for s in r["sources"]]}


if __name__ == "__main__":
    uvicorn.run(app, port=8000)
