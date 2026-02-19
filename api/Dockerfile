
FROM python:3.11-slim AS builder

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .


FROM python:3.11-slim


RUN apt-get update && apt-get install -y curl \
    && rm -rf /var/lib/apt/lists/*


RUN adduser --system --uid 1000 appuser

WORKDIR /app
COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=builder /app /app

EXPOSE 8080

USER appuser

CMD ["python", "app.py"]
