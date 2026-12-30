#!/bin/sh
set -e

if [ -z "${AISTUDIO_WEB_PASSWORD:-}" ] && [ -z "${AISTUDIO_ADMIN_PASSWORD:-}" ]; then
    echo "[entrypoint] ERROR: AISTUDIO_WEB_PASSWORD is not set." >&2
    echo "[entrypoint] Refusing to start without console authentication; no password is auto-generated." >&2
    echo "[entrypoint] Set it first, e.g. docker run -e AISTUDIO_WEB_PASSWORD=your-secret ..." >&2
    exit 1
fi

CONFIG_FILE="${AISTUDIO_CONFIG_FILE:-/app/data/config.yaml}"
TEMPLATE_FILE="/app/defaults/config.yaml"
FALLBACK_TEMPLATE="/app/config.yaml"

if [ ! -f "$CONFIG_FILE" ]; then
    if [ -f "$TEMPLATE_FILE" ]; then
        mkdir -p "$(dirname "$CONFIG_FILE")"
        cp "$TEMPLATE_FILE" "$CONFIG_FILE"
        echo "[entrypoint] Initialized default config.yaml at $CONFIG_FILE from $TEMPLATE_FILE"
    elif [ -f "$FALLBACK_TEMPLATE" ]; then
        mkdir -p "$(dirname "$CONFIG_FILE")"
        cp "$FALLBACK_TEMPLATE" "$CONFIG_FILE"
        echo "[entrypoint] Initialized default config.yaml at $CONFIG_FILE from $FALLBACK_TEMPLATE"
    fi
fi

exec "$@"
