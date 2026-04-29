#!/bin/sh
set -e

CONFIG=/etc/alertmanager/alertmanager.yml
PLATFORM_URL="${KLEFF_PLATFORM_URL:-http://api:8080}"
POLL_INTERVAL=30

fetch_config() {
  curl -sf "${PLATFORM_URL}/api/v1/monitoring/alertmanager-config" 2>/dev/null || true
}

echo "Fetching initial Alertmanager config from ${PLATFORM_URL}..."
while true; do
  CONFIG_CONTENT=$(fetch_config)
  if [ -n "$CONFIG_CONTENT" ]; then
    echo "$CONFIG_CONTENT" > "$CONFIG"
    echo "Initial config written."
    break
  fi
  echo "Platform not ready, retrying in 5s..."
  sleep 5
done

/bin/alertmanager \
  --config.file="$CONFIG" \
  --storage.path=/alertmanager \
  --web.listen-address=0.0.0.0:9093 &

AM_PID=$!

LAST_CONFIG=$(cat "$CONFIG")
while kill -0 "$AM_PID" 2>/dev/null; do
  sleep "$POLL_INTERVAL"
  NEW_CONFIG=$(fetch_config)
  if [ -n "$NEW_CONFIG" ] && [ "$NEW_CONFIG" != "$LAST_CONFIG" ]; then
    echo "Config changed, reloading Alertmanager..."
    echo "$NEW_CONFIG" > "$CONFIG"
    curl -sf -X POST "http://localhost:9093/-/reload" >/dev/null 2>&1 || true
    LAST_CONFIG="$NEW_CONFIG"
  fi
done
