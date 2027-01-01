# SEC Filings RAG

I built a retrieval-augmented generation (RAG) system that lets you ask natural language questions about SEC 10-K filings. Every answer is grounded in real filings with citations.

Live demo: https://sec-filings-rag-pi.vercel.app (frontend on Vercel, API on Render free plan)

![SEC Filings RAG chat UI](docs/screenshot.png)

## What it does

- I pull 10-K annual reports from SEC EDGAR for 10 major companies (Apple, Tesla, NVIDIA, Meta, Microsoft, Amazon, Google, JPMorgan, J&J, Walmart)
- I chunk and embed filings into a vector database (ChromaDB)
- I retrieve relevant sections using semantic search
- I generate grounded answers with citations to specific filings
- The chat frontend has company filtering and source pills

## Stack

**Backend:** Python, FastAPI, ChromaDB, ONNX Runtime (all-MiniLM-L6-v2)

**Frontend:** Next.js, TypeScript, Tailwind CSS

**Data:** SEC EDGAR API (free, public)

**Model:** Claude Haiku for answer generation

## Setup

### Prerequisites
- Python 3.12+
- Node.js 18+
- LLM API key

### Backend

```bash
cd sec-filings-rag
python -m venv .venv
source .venv/bin/activate  # or .venv\Scripts\activate on Windows
pip install -r requirements.txt

# Add your API key
echo "ANTHROPIC_API_KEY=your-key-here" > .env

# Pull filings from SEC EDGAR
python ingest.py

# Chunk and embed into vector DB
python embed.py

# Start API server
python api.py
```

The API runs at http://localhost:8000. Interactive docs are at http://localhost:8000/docs.

### Frontend

```bash
cd frontend
npm install
npm run dev
```

The frontend runs at http://localhost:3000.

### Docker (backend only)

```bash
# Build (after running ingest.py and embed.py locally)
docker build -t sec-filings-rag .
docker run -p 8000:8000 -e ANTHROPIC_API_KEY=your-key sec-filings-rag
```

## Deployment and cost controls

I deploy the API as a Docker service on Render's free plan (`render.yaml` sets `runtime: docker` and `plan: free`). That instance has 512 MB of RAM. Query embeddings use Chroma's ONNX MiniLM model, which keeps memory low enough to fit on that plan.

I added a few limits so a public demo does not run up a large bill:

- Each visitor can ask 3 questions per day. `api.py` tracks this by IP address. The default comes from `RATE_LIMIT` (3), and the window is 24 hours.
- Repeat questions are stored in an in-memory cache of up to 200 answers. If the same question and ticker pair comes in again, I return the cached answer and skip another model call.
- I estimate spend from token usage and stop new generations when spend reaches `SPEND_LIMIT` (default $4.00). Cached answers can still be returned after that.

The rate limit counters, cache, and spend total live in memory, so they reset if the Render service restarts or spins down.

## API Endpoints

| Endpoint | Method | Description |
|---|---|---|
| `/health` | GET | Health check |
| `/companies` | GET | List available companies |
| `/filings/{ticker}` | GET | List filings for a company |
| `/ask` | POST | Ask a question, get a cited answer |

### Example request

```bash
curl -X POST http://localhost:8000/ask \
  -H "Content-Type: application/json" \
  -d "{\"question\": \"What are Apple's biggest risk factors?\", \"ticker\": \"AAPL\"}"
```

## Evaluation

Run `python evaluate.py` to test retrieval quality across a 20-question test set.

Current results (top_k=12, no filter):
- Ticker accuracy: 100%
- Keyword recall: 92%

## Project structure

```
sec-filings-rag/
  config.py          # Company list, settings
  ingest.py          # Pull + clean SEC filings
  embed.py           # Chunk + embed into ChromaDB
  rag.py             # RAG pipeline (retrieve + generate)
  evaluate.py        # Retrieval evaluation
  api.py             # FastAPI backend
  frontend/          # Next.js chat interface
  data/
    clean/           # Cleaned filing text (git-tracked)
    vectordb/        # ChromaDB vector store
    raw/             # Raw HTML (git-ignored)
```

## License

MIT. See [LICENSE](LICENSE).
