FROM rust:1.83-bookworm AS build
WORKDIR /src
COPY Cargo.toml ./
COPY migrations ./migrations
COPY src ./src
RUN cargo build --release
FROM debian:bookworm-slim
RUN useradd --system --uid 10001 app && apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/target/release/triledger-api /usr/local/bin/triledger-api
USER 10001
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/triledger-api"]
