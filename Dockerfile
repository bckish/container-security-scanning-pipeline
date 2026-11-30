FROM alpine:3.24.3@sha256:be2656061b536c1883c4034790e21d0a09c5aaaf51968b89368a3c0371ea2c9a
RUN apk upgrade --no-cache && apk add --no-cache python3 \
    && adduser -D -u 10001 appuser
WORKDIR /app
COPY app.py .
USER 10001
EXPOSE 8080
CMD ["python3", "app.py"]
