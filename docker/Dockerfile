# Build the web app.
FROM oven/bun:1 AS web
WORKDIR /app
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile
COPY . .
RUN bun run build

# The server (Bun) and the iCloud helper (Python) run side by side in one container.
FROM python:3.13-slim
COPY --from=oven/bun:1 /usr/local/bin/bun /usr/local/bin/bun
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY server/icloud/requirements.txt server/icloud/requirements.txt
RUN python -m venv /opt/icloud && /opt/icloud/bin/pip install --no-cache-dir -r server/icloud/requirements.txt

COPY package.json bun.lock ./
RUN bun install --frozen-lockfile --production
COPY server server
COPY shared shared
COPY layouts/default.json layouts/default.json
COPY --from=web /app/dist dist
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Everything Hearth writes (this home's layout, the iCloud session, cached paintings).
ENV HEARTH_DATA=/data PORT=8787 \
    HEARTH_ICLOUD_CMD="/opt/icloud/bin/python server/icloud/bridge.py"
EXPOSE 8787
ENTRYPOINT ["/entrypoint.sh"]
