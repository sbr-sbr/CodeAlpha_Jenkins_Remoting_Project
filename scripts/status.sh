#!/bin/bash
# ─────────────────────────────────────────────────────────────
# status.sh – Show live status of all Jenkins containers
# ─────────────────────────────────────────────────────────────
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

echo "╔══════════════════════════════════════════════════════╗"
echo "║   Jenkins Remoting – Stack Status                    ║"
echo "╚══════════════════════════════════════════════════════╝"

echo ""
echo "── Container status ──────────────────────────────────"
docker compose ps

echo ""
echo "── Network ────────────────────────────────────────────"
docker network inspect jenkins-remoting-project_jenkins-net \
    --format '{{range .Containers}}  {{.Name}}: {{.IPv4Address}}{{"\n"}}{{end}}' 2>/dev/null \
    || echo "  Network not found (stack may be down)"

echo ""
echo "── Jenkins Health ─────────────────────────────────────"
if curl -sf http://localhost:8090/login > /dev/null 2>&1; then
    echo "  Controller: UP (http://localhost:8090)"
else
    echo "  Controller: DOWN or not reachable"
fi

echo ""
echo "── Recent logs (last 20 lines per container) ──────────"
for svc in jenkins-controller agent-linux agent-arm-sim; do
    echo ""
    echo "--- $svc ---"
    docker compose logs --tail=20 "$svc" 2>/dev/null || echo "  (not running)"
done
