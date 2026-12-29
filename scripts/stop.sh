#!/bin/bash
# ─────────────────────────────────────────────────────────────
# stop.sh – Stop the Jenkins Remoting stack
# ─────────────────────────────────────────────────────────────
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

echo "Stopping Jenkins Remoting stack..."
docker compose down

echo "Stack stopped. Data volumes are preserved."
echo "To also remove volumes: docker compose down -v"
