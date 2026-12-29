# ─────────────────────────────────────────────────────────────
# Jenkins Remote Agent – ARM64 Simulation (via QEMU on x86_64)
# Label : arm64  arm-sim  cross-compile
# Role  : Simulates an ARM64 build environment for cross-compile
#         and architecture-specific test jobs.
# ─────────────────────────────────────────────────────────────

# Use ARM64 base image; Docker + QEMU will handle the translation on x86_64.
# On a native ARM64 host this runs natively.
FROM --platform=linux/arm64 jenkins/inbound-agent:latest-jdk17

USER root

# Install QEMU static binaries (needed inside the container for
# any sub-processes that execute ARM64 ELFs on x86_64 host)
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        git \
        curl \
        wget \
        unzip \
        gcc \
        gcc-aarch64-linux-gnu \
        binutils-aarch64-linux-gnu \
        qemu-user-static \
        libc6-dev \
        file \
    && rm -rf /var/lib/apt/lists/*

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
