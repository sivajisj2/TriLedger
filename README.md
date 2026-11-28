# TriLedger

**Institutional asset settlement and consortium governance platform** — an engineering project for exploring how a permissioned Ethereum ledger and a governed consortium ledger can support an auditable institutional delivery-versus-payment workflow.

> Development status: initial repository baseline. No running network, deployed application, test results, audit, or production deployment is claimed yet. All example institutions and assets are intended to be synthetic.

## Dashboard preview

Captured from the locally running production build. The page shows the current development UI and an empty state; metrics and ledger health are intentionally unpopulated because live Besu and Fabric integrations are not yet available.

![TriLedger dashboard development preview](docs/screenshots/dashboard.png)

## Intended design

TriLedger assigns distinct responsibilities to two permissioned ledgers:

- **Hyperledger Besu (QBFT)** is the authoritative settlement ledger. Solidity contracts are intended to enforce regulated token transfers and atomic DvP.
- **Hyperledger Fabric** is the authoritative consortium governance and approval ledger. Go chaincode records proposals, approvals, and settlement evidence.
- **Rust services and PostgreSQL** coordinate durable workflows and maintain rebuildable projections. They do not override ledger outcomes.
- **Next.js** provides an institutional operations interface backed by the service APIs.

The intended workflow is Fabric approval → independent threshold authorization → atomic Besu settlement → Fabric evidence → reconciliation. This is a coordinated workflow with an explicit attestation trust model, not a trustless cross-chain bridge.

## Repository status

This checkout currently contains the project brief and implementation tracking documents. Components, integrations, tests, operational metrics, and deployment artifacts will be described as complete only after they exist and have been verified. See [PROGRESS.md](PROGRESS.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Local prerequisites

The target developer workflow uses Git, Docker Engine, and Docker Compose, with Rust, Go, Node.js, Foundry, Besu, and Fabric running in containers. Docker is not installed in the environment used to initialize this checkout, so startup and integration claims are currently unverified.

The intended eventual startup interface is:

```sh
cp .env.example .env
docker compose up --build -d
```

It is not yet operational. Follow [docs/PROJECT_SPECIFICATION.md](docs/PROJECT_SPECIFICATION.md) for scope and [docs/DOCKER_SETUP.md](docs/DOCKER_SETUP.md) for current setup status.

## Security and scope

This is a development and portfolio project. It does not claim ERC-3643 conformance, regulatory certification, a security audit, production key management, or production readiness. Use fictional organizations and synthetic assets only. Never commit generated identities, private keys, tokens, or enrollment secrets.
