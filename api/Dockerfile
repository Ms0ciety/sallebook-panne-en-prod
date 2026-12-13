FROM python:3.12

ENV DB_PASSWORD=sallebook2026

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

EXPOSE 8000

CMD ["gunicorn", "--bind", "127.0.0.1:8000", "--workers", "2", "app:app"]
