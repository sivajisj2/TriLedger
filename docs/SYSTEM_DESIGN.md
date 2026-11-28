# System design status

The target durable state machine is specified in `PROJECT_SPECIFICATION.md`. The current Rust module implements a transition guard and a minimal API, but has no durable persistence, authorization, idempotency key store, outbox, ledger adapters, signatures, or worker recovery. These are outstanding implementation requirements.
