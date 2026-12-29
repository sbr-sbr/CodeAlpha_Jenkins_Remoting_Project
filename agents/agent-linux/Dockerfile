# ─────────────────────────────────────────────────────────────
# Jenkins Remote Agent – Linux (x86_64)
# Label : linux  x86_64  jdk17  maven
# Role  : General-purpose build agent; runs on amd64 host
# ─────────────────────────────────────────────────────────────
FROM jenkins/inbound-agent:latest-jdk17

USER root

# Install build tools: Maven, Git, curl, unzip, Python3
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        git \
        curl \
        wget \
        unzip \
        maven \
        python3 \
        python3-pip \
        docker.io \
    && rm -rf /var/lib/apt/lists/*

# Node.js LTS (via NodeSource)
RUN curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - && \
    apt-get install -y nodejs && \
    rm -rf /var/lib/apt/lists/*

# Give jenkins user docker group access (DinD read-only via socket)
RUN usermod -aG docker jenkins || true

# Create workspace directory with correct ownership
RUN mkdir -p /home/jenkins/workspace && \
    chown -R jenkins:jenkins /home/jenkins

USER jenkins

# Copy custom entrypoint
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

USER root
RUN chmod +x /usr/local/bin/entrypoint.sh
USER jenkins

WORKDIR /home/jenkins

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
