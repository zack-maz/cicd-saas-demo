# Pin the base image; Dependabot or Renovate can bump it on purpose.
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY src/ ./src
USER 10001
EXPOSE 8080
CMD ["python", "-m", "src.server"]
