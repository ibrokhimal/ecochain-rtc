# Build from the repository root:
#   docker build -f backend/deploy/Dockerfile -t ecochain-meet-backend:<commit> .
# The RTC server is only a test dependency, but Cargo needs its manifest.
FROM rust:1.96-slim-bookworm AS build
WORKDIR /app
COPY server/Cargo.toml server/Cargo.toml
COPY server/src server/src
COPY backend/Cargo.toml backend/Cargo.lock backend/
COPY backend/src backend/src
COPY backend/migrations backend/migrations
WORKDIR /app/backend
RUN cargo build --release --locked --bin ecochain-meet-backend

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* && useradd --system --uid 10003 meet
COPY --from=build /app/backend/target/release/ecochain-meet-backend /usr/local/bin/
USER 10003
ENV MEET_CONFIG=/etc/ecochain-meet/production.toml
CMD ["ecochain-meet-backend", "serve"]
