# ---------- MindEase FastAPI Backend Image ----------
# pyproject.toml: requires-python >=3.12,<3.13
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_MODULE=app.main:app \
    HF_HOME=/hf_cache

WORKDIR /app

# 1) Pehle sirf requirements copy -> Docker cache ki wajah se dobara build fast hota hai
COPY requirements.txt .
# av (PyAV, for Whisper): use a ready-made wheel, never build it from source (needs FFmpeg headers)
RUN pip install --no-cache-dir --only-binary=av -r requirements.txt

# 2) Phir baqi code
COPY . .

EXPOSE 8000

# APP_MODULE = "module:app_variable"  (MindEase: app.main:app, run from backend/)
CMD uvicorn ${APP_MODULE} --host 0.0.0.0 --port 8000
