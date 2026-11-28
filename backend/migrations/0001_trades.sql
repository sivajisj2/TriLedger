CREATE TABLE trades (
    id UUID PRIMARY KEY,
    tenant_id TEXT NOT NULL,
    seller TEXT NOT NULL,
    buyer TEXT NOT NULL,
    asset TEXT NOT NULL,
    asset_amount BIGINT NOT NULL CHECK (asset_amount > 0),
    cash_amount BIGINT NOT NULL CHECK (cash_amount > 0),
    state TEXT NOT NULL CHECK (state IN ('PROPOSED','APPROVAL_PENDING','APPROVED','SUBMISSION_PENDING','SUBMITTED','SETTLED_ON_BESU','RECONCILED','REJECTED','EXPIRED','CANCELLED','RETRYABLE_FAILURE','MANUAL_REVIEW')),
    besu_tx TEXT,
    idempotency_key TEXT NOT NULL,
    request_hash TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, idempotency_key)
);
CREATE INDEX trades_tenant_created ON trades (tenant_id, created_at DESC, id DESC);

CREATE TABLE outbox_events (
    id BIGSERIAL PRIMARY KEY,
    aggregate_id UUID NOT NULL REFERENCES trades(id),
    event_type TEXT NOT NULL,
    payload JSONB NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    published_at TIMESTAMPTZ
);
CREATE INDEX outbox_unpublished ON outbox_events(id) WHERE published_at IS NULL;
