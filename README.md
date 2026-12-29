# Jenkins Remoting Project

> CodeAlpha DevOps Internship – Task 2

A complete Docker-based Jenkins setup demonstrating remote agent connectivity, distributed builds, multi-architecture job execution, and node isolation using the **JNLP remoting protocol**.

---

## Learning Objectives

| Goal | How it is demonstrated |
|------|------------------------|
| Connect remote Jenkins nodes | Two inbound JNLP agents register automatically at startup |
| Distribute build load | Declarative pipeline assigns each stage to a specific node label |
| Run jobs on various architectures | `agent-linux` (x86_64) and `agent-arm-sim` (ARM64 via QEMU) |
| Improve security via node isolation | Controller runs zero executors; each agent has an isolated workspace and filesystem |
| Hands-on remoting experience | Jenkins remoting JAR, JNLP protocol, JCasC auto-configuration |

---

## Architecture

```
                        Docker Network: jenkins-net (172.30.0.0/24)
                        ┌──────────────────────────────────────────┐
   Browser              │                                          │
   port 8090 ──────────►│  jenkins-controller  (172.30.0.10)      │
                        │  - Jenkins LTS + JCasC                   │
                        │  - 0 executors (builds go to agents)     │
                        │  - JNLP port 50000                       │
                        │        ▲              ▲                  │
                        │   JNLP │         JNLP │                  │
                        │        │              │                  │
                        │  agent-linux         agent-arm-sim       │
                        │  (172.30.0.20)       (172.30.0.30)       │
                        │  x86_64, JDK17       ARM64 (QEMU sim)    │
                        │  Maven, Node.js       Cross-compile tools │
                        └──────────────────────────────────────────┘
```

**Remoting flow:**
1. Controller starts and applies JCasC – pre-registers both agent nodes.
2. Each agent container waits for the controller to be healthy.
3. Agent fetches its JNLP secret from `/computer/<name>/jenkins-agent.jnlp`.
4. Agent connects outbound via TCP/50000 (or WebSocket) using the remoting JAR.
5. Bidirectional encrypted channel is established; Jenkins assigns build tasks.

---

## Project Structure

```
CodeAlpha_Jenkins_Remoting_Project/
├── docker-compose.yml              # Full stack definition
│
├── controller/
│   ├── Dockerfile                  # Jenkins LTS + pre-installed plugins
│   └── plugins.txt                 # Plugin list (jenkins-plugin-cli format)
│
├── agents/
│   ├── agent-linux/
│   │   ├── Dockerfile              # JDK17, Maven, Node.js, Git
│   │   └── entrypoint.sh           # Wait → fetch secret → connect JNLP
│   └── agent-arm-sim/
│       ├── Dockerfile              # ARM64 platform, QEMU user-static, cross-tools
│       └── entrypoint.sh           # Same flow, reports ARM64 architecture
│
├── casc/
│   └── jenkins.yaml                # JCasC: users, nodes, tools, security
│
├── Jenkinsfile                     # Multi-node declarative pipeline demo
│
├── scripts/
│   ├── start.sh                    # Build images + bring stack up
│   ├── stop.sh                     # Tear down stack
│   └── status.sh                   # Live status + logs
│
└── README.md                       # This file
```

---

## Prerequisites

| Requirement | Minimum version |
|-------------|----------------|
| Docker Engine | 20.10+ |
| Docker Compose | v2 (plugin) |
| RAM | 4 GB free |
| Disk | 10 GB free |

For ARM64 simulation on an x86_64 host, `binfmt_misc` with QEMU static must be registered. The `start.sh` script handles this automatically.

---

## Quick Start

```bash
# 1. Clone / navigate to the project
cd CodeAlpha_Jenkins_Remoting_Project

# 2. Make scripts executable
chmod +x scripts/*.sh agents/*/entrypoint.sh

# 3. Start the stack (builds images + waits for Jenkins to be ready)
./scripts/start.sh

# 4. Open Jenkins
#    URL      : http://localhost:8090
#    Username : admin
#    Password : admin123
```

After startup, go to **Manage Jenkins → Nodes** to confirm both agents are connected.

---

## Running the Demo Pipeline

### From the Jenkins UI

1. Click **New Item → Pipeline** – name it `remoting-demo`.
2. Under **Pipeline**, choose **Pipeline script** and paste the contents of `Jenkinsfile`.
3. Click **Save**, then **Build Now**.

### From the CLI (requires the Jenkins CLI jar)

```bash
# Download CLI jar
curl -o jenkins-cli.jar http://localhost:8090/jnlpJars/jenkins-cli.jar

# Create and run the pipeline job
java -jar jenkins-cli.jar \
  -s http://localhost:8090 \
  -auth admin:admin123 \
  build remoting-demo -f -v
```

---

## Pipeline Stages

```
Checkout & Validate    →  agent-linux
        ↓
Parallel Build:
  Build: Linux x86_64  →  agent-linux   (stash: linux-artifact)
  Build: ARM64 Sim     →  agent-arm-sim  (stash: arm-artifact)
        ↓
Security Scan          →  agent-linux   (node isolation demo)
        ↓
Integration Test       →  agent-linux   (unstash both artifacts)
        ↓
Archive                →  agent-linux   (archiveArtifacts)
```

Each stage runs on a specific agent using **node labels**. The controller never executes a build step itself (`numExecutors: 0` in JCasC).

---

## Node Labels

| Agent | Labels | Executors |
|-------|--------|-----------|
| agent-linux | `linux x86_64 jdk17 maven` | 2 |
| agent-arm-sim | `arm64 arm-sim cross-compile` | 1 |

Target a specific node in your Jenkinsfile with:
```groovy
agent { label 'arm64' }
// or combine labels:
agent { label 'linux && maven' }
```

---

## Security Hardening Applied

| Control | Implementation |
|---------|----------------|
| Controller-only-no-build | `numExecutors: 0` on controller, `mode: EXCLUSIVE` |
| CSRF protection | `crumbIssuer` configured in JCasC |
| Remoting serialization filter | `remotingSecurity.enabled: true` |
| JNLP4 encrypted protocol | `agentProtocols: JNLP4-connect` |
| No anonymous read | `allowAnonymousRead: false` |
| Isolated agent workspaces | Each agent has its own Docker volume |
| No agent-to-agent access | Agents communicate only with the controller |

---

## Helper Scripts

| Script | Purpose |
|--------|---------|
| `./scripts/start.sh` | Build images, start stack, wait for healthy state |
| `./scripts/stop.sh` | Stop all containers (preserves volumes) |
| `./scripts/status.sh` | Container status, network IPs, last 20 log lines |

---

## Stopping the Stack

```bash
# Stop (keep data)
./scripts/stop.sh

# Stop and remove all data volumes
docker compose down -v
```

---

## Troubleshooting

**Agents show as "offline" in Jenkins UI**

The agents retry every 5 seconds for up to 5 minutes. Check agent logs:
```bash
docker compose logs -f agent-linux
docker compose logs -f agent-arm-sim
```

**JNLP secret fetch fails (HTTP 404)**

The JCasC node definition must match the agent name exactly. Check `casc/jenkins.yaml` — `name:` values must equal `JENKINS_AGENT_NAME` in `docker-compose.yml`.

**ARM64 image fails to build on x86_64**

Register QEMU:
```bash
docker run --rm --privileged multiarch/qemu-user-static --reset -p yes
```

**Port 8090 already in use**

```bash
# Change the host port in docker-compose.yml
ports:
  - "8888:8080"   # use 8888 instead
```

---

## Key Concepts Reference

| Concept | Description |
|---------|-------------|
| **Jenkins Remoting** | Java library that creates a bidirectional channel (over TCP or WebSocket) between controller and agent |
| **JNLP Inbound Agent** | Agent initiates the connection to the controller; no inbound firewall rules needed on agent host |
| **JNLP4-connect** | Encrypted, multiplexed remoting protocol; replaces legacy JNLP2/3 |
| **JCasC** | Configuration as Code plugin – declarative YAML replaces manual UI setup |
| **Node Labels** | Tags on agents; pipeline stages use `agent { label '...' }` to target specific nodes |
| **stash / unstash** | Built-in Jenkinsfile mechanism for passing files between nodes in a pipeline |

---

## Author

CodeAlpha DevOps Internship – Task 2  
December 2026
