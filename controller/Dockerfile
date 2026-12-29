# ─────────────────────────────────────────────────────────────
# Jenkins Controller Image
# Base : jenkins/jenkins:lts-jdk17
# Extras: pre-installed plugins, JCasC support, no setup wizard
# ─────────────────────────────────────────────────────────────
FROM jenkins/jenkins:lts-jdk17

# Run plugin install as root so we can also set ownership
USER root

# Install OS packages needed for health-check and utils
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends curl ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Copy plugin list and install
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt \
    --latest true --verbose

# Disable the setup wizard
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"

# JCasC config directory (also set in compose, here as fallback)
ENV CASC_JENKINS_CONFIG=/var/jenkins_home/casc_configs

# Expose JNLP agent port
EXPOSE 50000
EXPOSE 8080

# Drop back to the jenkins user
USER jenkins
