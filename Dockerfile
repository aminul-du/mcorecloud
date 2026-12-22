# syntax=docker/dockerfile:1.7
FROM rust:1-trixie AS builder
WORKDIR /src
COPY Cargo.toml rust-toolchain.toml ./
COPY crates ./crates
RUN cargo build --release --locked

FROM debian:13.8-slim AS runtime
RUN groupadd --system --gid 10001 mcore && useradd --system --uid 10001 --gid mcore --home-dir /nonexistent --shell /usr/sbin/nologin mcore
WORKDIR /app
COPY --from=builder --chown=10001:10001 /src/target/release/mcore-api /usr/local/bin/mcore-api
USER 10001:10001
ENV MCORE_BIND_ADDR=0.0.0.0:8080
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 CMD ["/usr/local/bin/mcore-api", "--healthcheck"]
ENTRYPOINT ["/usr/local/bin/mcore-api"]
