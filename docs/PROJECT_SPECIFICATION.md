# TriLedger Project Specification

This file preserves the user's supplied project brief in a concise, implementation-oriented form. It is the primary acceptance reference; scope must not be silently dropped. The original repository contained no prior specification document.

## Purpose and trust boundaries

TriLedger is a synthetic institutional asset settlement and consortium governance platform. Institutions register organizations and investors, perform synthetic KYC/AML eligibility checks, approve instruments and trades, issue regulated security tokens and mock cash tokens, execute atomic delivery-versus-payment (DvP), freeze/revoke eligibility, reconcile ledgers, and inspect independently verifiable audit evidence. Besu is authoritative for settlement; Fabric is authoritative for governance and approvals; PostgreSQL stores orchestration and rebuildable projections only.

## Required ledger implementation

### Besu

Use an actual private Ethereum-compatible Besu QBFT network with four independently identified validators and two non-validator RPC nodes. Provide discovery/bootnode configuration, complete genesis, configurable chain ID/block period/epoch/request timeout, node and account permissioning, persistent storage, gas policy, restricted administration RPC, validator membership governance, health checks, Prometheus metrics, isolated networks, and automated bootstrap. Demonstrate block production, one-validator failure, two-validator quorum loss, recovery, proposer round changes, unauthorized node rejection, validator add/remove, and RPC fallback against real Besu nodes. Document QBFT, IBFT, PBFT, PoA, Byzantine faults, quorum, safety, liveness, and finality.

### Solidity

Use Solidity, Foundry, and OpenZeppelin for `RegulatedAssetToken`, `SettlementCashToken`, `IdentityRegistry`, `ComplianceModule`, `AssetRegistry`, `SettlementEngine`, `Escrow`, and `ConsortiumGovernance`. Include ERC-20 compatibility and accurately scoped ERC-3643-style identity/compliance controls; eligibility and expiry; role-based mint/burn; restricted/frozen transfers; atomic DvP; EIP-712 authorizations; threshold signatures; nonce/replay defense; expiry/cancellation; reentrancy protection; SafeERC20; CEI; pause; multisig governance; justified upgrades; events/custom errors; gas care; and financial conservation invariants. Test access control, duplicate settlement, expired/revoked credentials, balance/allowance attacks, malicious tokens, reentrancy, replay, and atomic rollback with unit, integration, fuzz, and invariant suites. Deploy automatically to Besu. Do not claim full ERC-3643 conformance without verification.

### Fabric

Use a real Fabric 3.x network with IssuerMSP, CustodianMSP, SettlementMSP, and ComplianceMSP; Fabric CAs; MSP and enrollment/TLS identities; peers; four SmartBFT orderers and an alternative Raft profile; channels, policies/ACLs, gossip, CouchDB, endorsement and state-based endorsement, private data collections, revocation/renewal, lifecycle scripts, persistence, Gateway integration, and Prometheus metrics. Repeatably initialize identities/network/channels and package/install/approve/commit chaincode. Demonstrate SmartBFT and Raft failures; test authorization, endorsement, MVCC, private-data isolation, orderer failure, and certificate rotation. Explain execute-order-validate and contrast Fabric consensus with QBFT.

## Chaincode, Gateway, and services

Go chaincode uses Fabric Contract API, deterministic serialization, explicit transitions, composite keys, client identity and MSP/attribute authorization, transient/private data APIs, events, and structured errors. It covers counterparties, identity eligibility, instrument approvals, trades, approvals/rejections/cancellations, settlement authorization/evidence, compliance revocation, and governance. Avoid nondeterminism, external HTTP, local randomness, and local wall-clock dependencies.

Go Gateway service supports evaluate, endorse/submit, commit-status verification, events, gRPC/mTLS, cancellation/timeouts, structured logs, and secure identity handling.

Rust services use Axum, Tokio, Alloy, SQLx, PostgreSQL, Serde, tracing, and OpenTelemetry. Components include API, orchestrator, EVM/Fabric adapters, event indexer, reconciliation, audit, auth, and jobs. Implement OpenAPI, OIDC/JWT, RBAC/tenant isolation, validation/pagination/rate limits/correlation IDs, migrations, transactional outbox, idempotency, durable state, deduplication, EVM nonce safety, retry classification/backoff, circuit breakers/RPC fallback, graceful shutdown, health/readiness, metrics and tracing. Use at-least-once delivery with idempotent handlers. Persist signed transaction identifiers before broadcast; reconcile after timeouts. Never claim exactly-once or cross-ledger atomicity.

## Cross-ledger workflow

Register investor → synthetic KYC → propose instrument → Fabric approvals → issue tokens on Besu → create trade → Fabric business approvals → verify valid Fabric commit → independent threshold signatures for EIP-712 authorization → submit Besu DvP → verify finalized receipt/event → write evidence to Fabric → reconcile both ledgers → show audit timeline. Durable states: PROPOSED, APPROVAL_PENDING, APPROVED, SUBMISSION_PENDING, SUBMITTED, SETTLED_ON_BESU, RECONCILED plus rejected, expired, cancelled, retryable-failure, and manual-review outcomes. Handle partial failures, duplicates, crashes, invalid commits, EVM reverts, expiry, and outages. Explain attestation trust; this is not a trustless bridge.

## Frontend and operations

Next.js/TypeScript/Tailwind and accessible component/chart libraries; institutional banking quality, responsive light/dark modes, loading/error/empty states. Provide onboarding, identity/KYC, instrument/token issuance, balances, trades, approvals, settlement timeline, cross-ledger explorer, Besu/Fabric topology and health, reconciliation exceptions, evidence, governance, metrics/settings. Connect to actual APIs and label seeded synthetic data; never fabricate live chain data.

## Docker, Kubernetes, observability, security

Root Compose and suitable profiles; pinned images; multi-stage Rust, Go Gateway/chaincode, Next.js, and Foundry containers; Besu/Fabric/CA/peer/orderer/CouchDB/PostgreSQL/OIDC/Prometheus/Grafana/OTel/reverse-proxy; named volumes, isolated internal networks, `.env.example`, health checks, readiness-based dependencies, initialization/deployment jobs. Host target is Docker, Compose, Git. Document Windows/WSL2 and Linux; provide `make doctor/bootstrap/up/status/logs/seed/demo/test/integration/e2e/chaos/benchmark/backup/restore/down`; destructive reset requires explicit confirmation. Resource-conscious profile must disclose validator/fault-tolerance differences.

Provide Kubernetes/Helm/Terraform artifacts (stateful workloads, secure secrets, PVCs, network policies, PDBs, resources, anti-affinity/topology spread, TLS ingress, rolling deployments, scaling) and local validation without paid provisioning. Metrics/dashboards/alerts cover both ledgers, API/workers, settlement, outbox, reconciliation, certificates, and infrastructure. Add structured JSON logs, traces, runbooks, backup/recovery and upgrade guidance.

Security: least privilege, defense in depth, secure secrets, KMS/HSM-compatible signer interface and explicit dev signer, mTLS, RBAC/ABAC, network isolation, replay prevention, audit, secure headers/CORS/body limits, pinned dependencies, hardened non-root containers, secret/SCA/SBOM/container scans and Solidity analysis, threat model. Never commit secrets or generated production identities. Do not claim certification or independent audit.

## Verification, documentation, delivery

Run component tests: Foundry unit/fuzz/invariant; Go unit and Fabric integration; Rust unit/API/PostgreSQL/idempotency/replay/workflow/reconciliation/concurrency; frontend tests and Playwright/a11y/responsive; real-ledger quorum/orderer/failover/restart/recovery/backup; full DvP independently verified on both ledgers. Report actual commands, environment, results, failures, coverage, and limitations; target 85% critical logic without inventing coverage.

CI includes Rust fmt/Clippy/tests, Go fmt/vet/tests, Solidity/Foundry, frontend lint/types/tests/build, Compose validation, resource-feasible integration, Slither, secret/dependency/container scanning, SBOM, Helm/Terraform validation, and release artifacts.

Maintain docs for architecture, system design, both networks, consensus, contracts, chaincode, workflow, API/database/security/threat model, Docker/deployment/testing/benchmarks/DR, operations, role mapping, interview prep, ADRs and runbooks. Use Mermaid. Capture genuine Playwright screenshots only after the app runs. Recruiter demo and resume claims must reflect completed work only.

Implementation must proceed through tracked phases and preserve user changes. Inspect repository/spec/resources/docs first, update `IMPLEMENTATION_PLAN.md` and `PROGRESS.md`, verify each phase, and commit working milestones. Push to the stated GitHub repo when possible. Release v1.0.0 only after core acceptance. Never deploy paid infrastructure without approval or fabricate public URLs. Final report includes commit/release, startup/access, architecture/features, test/security/benchmark evidence, screenshots/docs, CI, requirements, limitations/blockers, and verified project summary.
