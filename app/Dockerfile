FROM python:3.13-slim
WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY *.py ./
USER nobody
EXPOSE 8000
CMD ["sh", "-c", "python seed.py && exec gunicorn --bind 0.0.0.0:8000 --workers 2 app:app"]
