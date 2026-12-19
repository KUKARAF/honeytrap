# syntax=docker/dockerfile:1
FROM rust:1-alpine AS builder
RUN apk add --no-cache musl-dev
WORKDIR /build
# Set by BuildKit to the architecture of the image being built.
ARG TARGETARCH
RUN case "$TARGETARCH" in \
      amd64) echo x86_64-unknown-linux-musl ;; \
      arm64) echo aarch64-unknown-linux-musl ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac > /rust-target && rustup target add "$(cat /rust-target)"

COPY Cargo.toml Cargo.lock ./
COPY src ./src
RUN cargo build --release --target "$(cat /rust-target)" \
    && cp "target/$(cat /rust-target)/release/honeytrap" /honeytrap

FROM scratch AS final
COPY --from=builder /honeytrap /honeytrap
COPY templates /templates
EXPOSE 8090
ENTRYPOINT ["/honeytrap", "serve", "--listen", "0.0.0.0:8090", "--templates", "/templates"]
