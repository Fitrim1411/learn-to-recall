| Retriever | Hit@4 | MRR@10 |
|---|---|---|
| BM25 only | 96% | 0.90 |
| Dense, English MiniLM (v1) | 64% | 0.55 |
| Hybrid RRF, English MiniLM (v1) | 81% | 0.77 |
| Dense, multilingual MiniLM | 94% | 0.89 |
| **Hybrid RRF, multilingual MiniLM (v2)** | 100% | 0.94 |

70 hand-checked questions, 1496 chunks from a 280-page textbook.

| Grounding (Gemma 3 4B, v2 retriever) | Result |
|---|---|
| Answer cites the source page | 65/70 (93%) |
| Refuses an answerable question | 7/70 |
| Refuses an out-of-scope question | 15/15 (100%) |
