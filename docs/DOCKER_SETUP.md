# Docker Setup

## Current status

Docker Engine and Docker Compose are not available in the environment used to prepare this checkout. No Compose stack or containerized workflow is currently implemented or verified. The documented target is Docker Engine + Compose on Linux or Docker Desktop with WSL2 on Windows. This page will be updated as infrastructure is implemented and tested.

## Intended startup

```sh
cp .env.example .env
docker compose up --build -d
```

These commands are target workflow only and cannot succeed until Compose files and required environment are delivered. Never place real credentials in `.env` or commit it.
