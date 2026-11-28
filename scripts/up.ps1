$ErrorActionPreference = 'Stop'
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Docker is required. Install Docker Desktop with WSL2 integration, then retry.' }
docker compose up --build -d
if ($LASTEXITCODE -ne 0) { throw 'docker compose startup failed' }
