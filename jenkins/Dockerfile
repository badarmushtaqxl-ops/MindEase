# Jenkins + Docker CLI (taa ke Jenkins laptop ke Docker se images bana sake)
# Fully automated: plugins are installed here, everything else comes from
# casc.yaml (Configuration as Code) - no setup wizard, no clicking.
FROM jenkins/jenkins:lts-jdk17
USER root
RUN apt-get update && apt-get install -y ca-certificates curl gnupg \
 && install -m 0755 -d /etc/apt/keyrings \
 && curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc \
 && chmod a+r /etc/apt/keyrings/docker.asc \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo $VERSION_CODENAME) stable" > /etc/apt/sources.list.d/docker.list \
 && apt-get update && apt-get install -y docker-ce-cli docker-compose-plugin \
 && rm -rf /var/lib/apt/lists/*

# The project is mounted read-only at /repo (owned by another user): let git use it.
RUN git config --system --add safe.directory '*'

# Plugins for the pipeline, credentials, stage view and Configuration as Code.
RUN jenkins-plugin-cli --plugins \
    workflow-aggregator \
    git \
    credentials \
    credentials-binding \
    plain-credentials \
    pipeline-stage-view \
    configuration-as-code \
    job-dsl
