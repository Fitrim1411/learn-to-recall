# LearnToRecall: Chat With Your Textbook

A native macOS app: open a school textbook PDF, get **flashcards** for any pages, and chat with the **whole book**. Every answer cites the page. It runs fully on a Mac (Apple Silicon) with no cloud and no internet once the models are downloaded.

**[Watch the demo](media/learntorecall-demo.mp4)**: a real screen recording of the macOS app (1:47, with the generation wait cut).

![app](media/app.png)

## Results

Tested on *Ilmu Pengetahuan Sosial, Kelas VII* (280 pages, Indonesian), split into 1,496 chunks.

**Retrieval.** Is the page the question came from among the 4 chunks the LLM reads? (70 hand-checked questions)

| Retriever | Hit@4 | MRR@10 |
|---|---|---|
| BM25 only | 96% | 0.90 |
| Dense, English MiniLM (v1) | 64% | 0.55 |
| Hybrid RRF, English MiniLM (v1) | 81% | 0.77 |
| Dense, multilingual MiniLM | 94% | 0.89 |
| **Hybrid RRF, multilingual MiniLM (v2)** | **100%** | **0.94** |

**Answers** (Gemma 3 4B, 8-bit, MLX):

| Grounding check | Result |
|---|---|
| Answer cites the source page | 65/70 (93%) |
| Off-topic question refused (e.g. "Who won the 2022 World Cup?") | 15/15 |
| Answerable question wrongly refused | 7/70 (10%) |

**What this shows**

- **The v1 hybrid was worse than plain keyword search** (81% vs 96%). Its embedder, `all-MiniLM-L6-v2`, is English-only, and the book is Indonesian, so it pulled wrong pages into the fusion. Swapping to a multilingual MiniLM (same size, same speed) fixed it.
- **The model refuses rather than invents.** It refused all 15 off-topic questions. The cost is a 10% over-refusal rate, which a larger model or a looser prompt would trade against hallucination risk.
- **Caveat:** the questions were written by an LLM (Qwen3 8B) from sampled chunks and then hand-filtered (10 of 80 dropped, with the reasons kept in `questions.json`). They still share wording with the book, which is why BM25 scores so well. Treat 100% as "no failures on this set", not a guarantee for real student phrasing.

## How it works

```
PDF ─► PyMuPDF text ─► 3-sentence sliding windows (1 overlap, per page)
                           │
              ┌────────────┴────────────┐
           BM25 (words)        multilingual MiniLM (cosine)
              └──── Reciprocal Rank Fusion (k=60) ────┘
                           │ top 4 chunks + page numbers
                Gemma 3 4B: answer only from these, cite (Halaman X),
                or say "Materi ini tidak membahasnya."
```

Flashcards use the same model: each page becomes 3 Q&A cards in JSON, about 7 s per page on an M-series Mac.

```
ltr/pipeline.py      read, chunk, hybrid index (~70 lines, numpy instead of a vector DB)
ltr/llm.py           grounded answer + flashcard prompts
app.py               FastAPI backend (serves the Mac app and a small web UI)
mac-app/             SwiftUI macOS app: generate a deck, study, chat
index.html           web UI for trying it without Xcode
benchmark/           question generation, retrieval + grounding checks, results.md
```

## Run

```bash
pip install -r requirements.txt
python app.py            # backend on http://localhost:8000
open mac-app/main-study-app.xcodeproj   # run the macOS app (or use the web UI at localhost:8000)
```

The first run downloads Gemma 3 4B (about 4.5 GB) and the embedder (about 470 MB). To reproduce the benchmark, download the textbook from [buku.kemdikbud.go.id](https://buku.kemdikbud.go.id) (it isn't redistributed here), then run:

```bash
python benchmark/retrieval.py IPS_BS_KLS_VII_Rev.pdf
python benchmark/answers.py   IPS_BS_KLS_VII_Rev.pdf
```

## Background

This was a team project at the Apple Developer Institute (AI/ML, Challenge 1). v1 had the ingestion engine, the hybrid RRF store, the grounded prompt and the Qwen2.5-VL flashcards. The SwiftUI macOS app in `mac-app/` was built by teammate Khresna Sariyanto. This v2 is by Fitri Maharani: a compact rewrite of the backend that keeps those ideas, measures them, and fixes what the numbers showed. It also adds a few app fixes: a back button, chat for new decks, typed page ranges, and running MLX on one thread so background flashcard jobs don't crash the GPU.
