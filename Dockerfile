FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Bake Chroma's ONNX MiniLM so cold starts do not download the model
RUN python -c "from chromadb.utils.embedding_functions import ONNXMiniLM_L6_V2; ONNXMiniLM_L6_V2(preferred_providers=['CPUExecutionProvider'])(['warmup'])"

# Copy application code
COPY config.py .
COPY rag.py .
COPY api.py .

# Copy pre-built vector database
COPY data/vectordb/ data/vectordb/

EXPOSE 8000

CMD uvicorn api:app --host 0.0.0.0 --port ${PORT:-8000}
