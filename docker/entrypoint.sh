#!/bin/sh
set -e
mkdir -p "$HEARTH_DATA/cache/icloud"

# The iCloud helper, restarted if it ever exits. It listens only inside this container.
(
  while true; do
    /opt/icloud/bin/python /app/server/icloud/bridge.py || echo "icloud: helper exited; restarting in 5s"
    sleep 5
  done
) &

exec bun run server/index.ts
