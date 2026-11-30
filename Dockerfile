FROM python:3.13-slim@sha256:7249d5587b78209a006dc4a3b5340678f84ea729239193aa559962cd8c1fce50
WORKDIR /app
COPY app.py .
RUN useradd --create-home --uid 10001 appuser
USER 10001
EXPOSE 8080
CMD ["python", "app.py"]
