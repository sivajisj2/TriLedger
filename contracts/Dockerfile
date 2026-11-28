FROM ghcr.io/foundry-rs/foundry:v1.0.0
WORKDIR /workspace
COPY foundry.toml .
COPY src ./src
COPY test ./test
RUN forge build
ENTRYPOINT ["forge"]
