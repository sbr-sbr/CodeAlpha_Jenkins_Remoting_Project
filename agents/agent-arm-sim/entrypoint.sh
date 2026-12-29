#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Agent Entrypoint: agent-arm-sim
# Purpose: Wait for Jenkins controller, fetch the JNLP secret,
#          then connect via jenkins-agent (remoting JAR).
#          ARM64 simulation note: QEMU user-static handles ELF
#          translation transparently — no extra steps needed here.
# ─────────────────────────────────────────────────────────────
set -euo pipefail

JENKINS_URL="${JENKINS_URL:-http://jenkins-controller:8080}"
AGENT_NAME="${JENKINS_AGENT_NAME:-agent-arm-sim}"
WORK_DIR="${JENKINS_AGENT_WORKDIR:-/home/jenkins/workspace}"
TUNNEL="${JENKINS_TUNNEL:-jenkins-controller:50000}"

echo "[entrypoint] Starting agent: ${AGENT_NAME}"
echo "[entrypoint] Controller URL: ${JENKINS_URL}"
echo "[entrypoint] Architecture:   $(uname -m)"
echo "[entrypoint] Tunnel:         ${TUNNEL}"

# ── 1. Wait for Jenkins controller ───────────────────────────
wait_for_jenkins() {
    local attempts=0
    local max_attempts=60
    echo "[entrypoint] Waiting for Jenkins controller..."
    until curl -sf "${JENKINS_URL}/login" > /dev/null 2>&1; do
        attempts=$((attempts + 1))
        if [ "$attempts" -ge "$max_attempts" ]; then
            echo "[entrypoint] ERROR: Jenkins controller not reachable." >&2
            exit 1
        fi
        echo "[entrypoint] Not ready (attempt ${attempts}/${max_attempts}) — sleeping 5s..."
        sleep 5
    done
    echo "[entrypoint] Jenkins controller is up."
}

# ── 2. Fetch JNLP agent secret ───────────────────────────────
fetch_secret() {
    local secret
    local attempts=0
    local max_attempts=30
    echo "[entrypoint] Fetching JNLP secret for ${AGENT_NAME}..."
    until secret=$(curl -sf \
            --user "admin:admin123" \
            "${JENKINS_URL}/computer/${AGENT_NAME}/jenkins-agent.jnlp" \
        | grep -oP '(?<=<argument>)[0-9a-f]{64}(?=</argument>)' | head -1); do
        attempts=$((attempts + 1))
        if [ "$attempts" -ge "$max_attempts" ]; then
            echo "[entrypoint] ERROR: Could not fetch secret after ${max_attempts} attempts." >&2
            exit 1
        fi
        echo "[entrypoint] Node not yet registered (attempt ${attempts}/${max_attempts}) — sleeping 5s..."
        sleep 5
    done
    echo "[entrypoint] Secret fetched successfully."
    echo "$secret"
}

# ── 3. Connect via JNLP ─────────────────────────────────────
connect_agent() {
    local secret="$1"
    mkdir -p "${WORK_DIR}"
    echo "[entrypoint] Connecting arm-sim agent via JNLP..."
    exec java \
        -jar /usr/share/jenkins/agent.jar \
        -url "${JENKINS_URL}" \
        -name "${AGENT_NAME}" \
        -secret "${secret}" \
        -workDir "${WORK_DIR}" \
        -tunnel "${TUNNEL}" \
        -webSocket
}

# ── Main ─────────────────────────────────────────────────────
wait_for_jenkins
SECRET=$(fetch_secret)
connect_agent "$SECRET"
