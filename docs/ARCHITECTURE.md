# Architecture (implementation status)

```mermaid
flowchart LR
  UI[Next.js operations UI] --> API[Rust Axum API]
  API --> PG[(PostgreSQL target projection/workflow store)]
  API --> F[Fabric Gateway target]
  API --> B[Besu RPC target]
  F --> FC[Fabric chaincode]
  B --> SC[Solidity settlement contracts]
```

The intended authority boundary remains: Fabric governs consortium approvals; Besu records settlement; SQL is a rebuildable orchestration projection. Current source is an early slice: the API keeps trades in process memory, and Fabric Gateway, Alloy RPC, persistent SQL, authorization, and cross-ledger workers are not implemented. The current Compose profile does not create a four-validator quorum. Do not use it for settlement.
