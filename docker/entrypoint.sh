#!/bin/sh
set -e
mkdir -p "$HEARTH_DATA/cache/icloud"
# The server starts the iCloud helper itself (HEARTH_ICLOUD_CMD) and restarts it if it stops.
exec bun run server/index.ts
