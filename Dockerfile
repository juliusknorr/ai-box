# syntax=docker/dockerfile:1
# Shared base: Node + common dev tooling the agents like to shell out to.
FROM node:22-bookworm-slim AS base
RUN apt-get update && apt-get install -y --no-install-recommends \
      git ca-certificates curl ripgrep fd-find jq less openssh-client \
      python3 make g++ procps tini \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd \
    && rm -rf /var/lib/apt/lists/*
ENV HOME=/home/agent NPM_CONFIG_UPDATE_NOTIFIER=false
ENTRYPOINT ["/usr/bin/tini", "--"]

FROM base AS opencode
# The npm "opencode-ai" package is stuck on 1.x; current releases ship as GitHub binaries.
# OPENCODE_VERSION: "latest" or a tag like "v2.5.1".
ARG OPENCODE_VERSION=latest
RUN set -eu; \
    if [ "$OPENCODE_VERSION" = latest ]; then base=https://github.com/anomalyco/opencode/releases/latest/download; \
    else base=https://github.com/anomalyco/opencode/releases/download/$OPENCODE_VERSION; fi; \
    mkdir /tmp/oc && curl -fsSL "$base/opencode-linux-x64.tar.gz" | tar -xz -C /tmp/oc \
    && install -m755 "$(find /tmp/oc -type f -name opencode | head -1)" /usr/local/bin/opencode \
    && rm -rf /tmp/oc
CMD ["opencode"]

FROM base AS pi
ARG PI_VERSION=latest
RUN npm install -g "@mariozechner/pi-coding-agent@${PI_VERSION}" && npm cache clean --force
CMD ["pi"]

FROM base AS agy
# Antigravity CLI. Version + checksum taken from the AUR antigravity-cli PKGBUILD.
ARG AGY_VERSION=1.5.25-4542227695927296
ARG AGY_SHA256=1b46028b579c9e14ddff352caa5d921a4e9c6bd81cdfa936ab4c48ec5c217210
RUN curl -fsSL -o /tmp/agy.tgz \
      "https://storage.googleapis.com/antigravity-public/antigravity-cli/${AGY_VERSION}/linux-x64/cli_linux_x64.tar.gz" \
    && echo "${AGY_SHA256}  /tmp/agy.tgz" | sha256sum -c - \
    && mkdir /tmp/agy && tar -xzf /tmp/agy.tgz -C /tmp/agy \
    && install -m755 /tmp/agy/antigravity /usr/local/bin/agy \
    && rm -rf /tmp/agy /tmp/agy.tgz
CMD ["agy"]

FROM base AS claude
ARG CLAUDE_VERSION=latest
RUN npm install -g "@anthropic-ai/claude-code@${CLAUDE_VERSION}" && npm cache clean --force
# The global npm prefix isn't writable by the runtime user; update by rebuilding instead.
ENV DISABLE_AUTOUPDATER=1
CMD ["claude"]

FROM base AS codex
ARG CODEX_VERSION=latest
RUN npm install -g "@openai/codex@${CODEX_VERSION}" && npm cache clean --force
CMD ["codex"]
