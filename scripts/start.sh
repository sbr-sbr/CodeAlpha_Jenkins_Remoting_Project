#!/bin/bash
# ─────────────────────────────────────────────────────────────
# start.sh – Start the Jenkins Remoting stack
# ─────────────────────────────────────────────────────────────
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "╔══════════════════════════════════════════════════════╗"
echo "║   Jenkins Remoting Project – Start                   ║"
echo "╚══════════════════════════════════════════════════════╝"

cd "$SCRIPT_DIR"

# ── Enable QEMU multi-arch support (required for arm-sim agent) ──
if ! docker run --rm --privileged multiarch/qemu-user-static --reset -p yes 2>/dev/null; then
    echo "[warn] QEMU multiarch registration skipped (may not be needed on ARM host)"
fi

echo "[start] Building images..."
docker compose build --parallel

echo "[start] Bringing stack up (detached)..."
docker compose up -d

echo ""
echo "[start] Waiting for Jenkins controller..."
attempt=0
max=30
until curl -sf http://localhost:8090/login > /dev/null 2>&1; do
    attempt=$((attempt + 1))
    [ "$attempt" -ge "$max" ] && echo "[start] Timeout waiting for Jenkins." && exit 1
    printf "  Waiting... (%d/%d)\r" "$attempt" "$max"
    sleep 5
done

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║   Jenkins is UP                                      ║"
echo "║   Web UI : http://localhost:8090                     ║"
echo "║   User   : admin   Password: admin123                ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
echo "Agent status:"
docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
