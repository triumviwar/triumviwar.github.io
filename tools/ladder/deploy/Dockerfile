# The ranked server in one image: the ladder service (Node), the game (for its headless match hosts) and Godot.
# Built from the repository's root:  docker compose -f tools/ladder/deploy/docker-compose.yml build
# Works on x86 (amd64) and ARM (arm64: Oracle's Always Free Ampere machines); docs/ranked_ladder.md has the steps.
FROM node:22-bookworm-slim

ARG GODOT_VERSION=4.7
ARG TARGETARCH
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip fontconfig libfontconfig1 \
 && rm -rf /var/lib/apt/lists/*
# Godot, the official Linux build for this machine's kind of processor (the same version the game is made with)
RUN set -eux; \
    case "${TARGETARCH:-amd64}" in amd64) arch=x86_64 ;; arm64) arch=arm64 ;; *) echo "no Godot build for $TARGETARCH"; exit 1 ;; esac; \
    curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.${arch}.zip"; \
    unzip -q /tmp/godot.zip -d /tmp/godot; \
    mv /tmp/godot/Godot_v${GODOT_VERSION}-stable_linux.${arch} /usr/local/bin/godot; \
    chmod +x /usr/local/bin/godot; rm -rf /tmp/godot /tmp/godot.zip; \
    godot --headless --version

RUN useradd --create-home --uid 10001 ladder && mkdir -p /data /game && chown ladder:ladder /data /game
USER ladder
WORKDIR /game
COPY --chown=ladder:ladder . /game
# the game's resources imported once, here (a match host then starts in seconds); the import's exit code is not
# reliable, so check that it made its folder
RUN godot --headless --path /game --import > /tmp/import.log 2>&1 || true; \
    test -d /game/.godot/imported || (tail -40 /tmp/import.log; exit 1)

ENV LADDER_PROJECT=/game \
    LADDER_GODOT=/usr/local/bin/godot \
    LADDER_DATA=/data \
    LADDER_HOST=0.0.0.0 \
    LADDER_PORT=8790 \
    NODE_NO_WARNINGS=1
VOLUME /data
EXPOSE 8790
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:8790/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "tools/ladder/ladder.mjs"]
