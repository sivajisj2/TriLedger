mod workflow;

use axum::{
    extract::{Query, State},
    http::{HeaderMap, StatusCode},
    routing::{get, post},
    Json, Router,
};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use sqlx::{postgres::PgPoolOptions, PgPool};
use std::net::SocketAddr;
use tower_http::{limit::RequestBodyLimitLayer, trace::TraceLayer};
use uuid::Uuid;

#[derive(Clone)]
struct AppState {
    db: PgPool,
}
#[derive(Deserialize, Serialize)]
struct CreateRequest {
    seller: String,
    buyer: String,
    asset: String,
    asset_amount: u64,
    cash_amount: u64,
}
#[derive(Deserialize)]
struct TradeQuery {
    tenant_id: Option<String>,
    limit: Option<i64>,
    offset: Option<i64>,
}
#[derive(Serialize)]
struct Health {
    status: &'static str,
    service: &'static str,
}

#[tokio::main]
async fn main() {
    tracing_subscriber::fmt()
        .json()
        .with_env_filter("info")
        .init();
    let database_url = std::env::var("DATABASE_URL").expect("DATABASE_URL must be configured");
    let db = PgPoolOptions::new()
        .max_connections(10)
        .connect(&database_url)
        .await
        .expect("connect PostgreSQL");
    sqlx::migrate!()
        .run(&db)
        .await
        .expect("run database migrations");
    let state = AppState { db };
    let app = Router::new()
        .route(
            "/health",
            get(|| async {
                Json(Health {
                    status: "ok",
                    service: "triledger-api",
                })
            }),
        )
        .route("/api/v1/trades", post(create_trade).get(list_trades))
        .layer(RequestBodyLimitLayer::new(64 * 1024))
        .layer(TraceLayer::new_for_http())
        .with_state(state);
    let addr: SocketAddr = "0.0.0.0:8080".parse().expect("static socket address");
    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("bind API listener");
    axum::serve(listener, app).await.expect("serve API");
}

async fn create_trade(
    State(state): State<AppState>,
    headers: HeaderMap,
    Json(req): Json<CreateRequest>,
) -> Result<(StatusCode, Json<workflow::Trade>), (StatusCode, String)> {
    if req.seller.trim().is_empty()
        || req.buyer.trim().is_empty()
        || req.asset.trim().is_empty()
        || req.seller == req.buyer
        || req.asset_amount == 0
        || req.cash_amount == 0
        || req.asset_amount > i64::MAX as u64
        || req.cash_amount > i64::MAX as u64
    {
        return Err((StatusCode::BAD_REQUEST, "invalid trade fields".into()));
    }
    let tenant_id = "local-development";
    let idem = headers
        .get("idempotency-key")
        .and_then(|v| v.to_str().ok())
        .filter(|v| !v.trim().is_empty())
        .ok_or((
            StatusCode::BAD_REQUEST,
            "Idempotency-Key header is required".into(),
        ))?
        .to_owned();
    let request_hash = format!(
        "{:x}",
        Sha256::digest(serde_json::to_vec(&req).map_err(internal)?)
    );
    let trade = workflow::Trade {
        id: Uuid::new_v4(),
        seller: req.seller,
        buyer: req.buyer,
        asset: req.asset,
        asset_amount: req.asset_amount,
        cash_amount: req.cash_amount,
        state: workflow::State::Proposed,
        besu_tx: None,
    };
    let payload = serde_json::to_value(&trade).map_err(internal)?;
    let mut tx = state.db.begin().await.map_err(internal)?;
    let inserted = sqlx::query("INSERT INTO trades (id,tenant_id,seller,buyer,asset,asset_amount,cash_amount,state,idempotency_key,request_hash) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) ON CONFLICT (tenant_id,idempotency_key) DO NOTHING")
        .bind(trade.id).bind(tenant_id).bind(&trade.seller).bind(&trade.buyer).bind(&trade.asset)
        .bind(trade.asset_amount as i64).bind(trade.cash_amount as i64).bind(trade.state.as_db()).bind(&idem).bind(&request_hash)
        .execute(&mut *tx).await.map_err(internal)?;
    if inserted.rows_affected() == 0 {
        tx.rollback().await.map_err(internal)?;
        let row = sqlx::query_as::<_, TradeRow>("SELECT id,seller,buyer,asset,asset_amount,cash_amount,state,besu_tx,request_hash FROM trades WHERE tenant_id=$1 AND idempotency_key=$2")
            .bind(tenant_id).bind(&idem).fetch_one(&state.db).await.map_err(internal)?;
        if row.request_hash != request_hash {
            return Err((
                StatusCode::CONFLICT,
                "Idempotency-Key was already used with a different request".into(),
            ));
        }
        return Ok((StatusCode::OK, Json(row.into())));
    }
    sqlx::query("INSERT INTO outbox_events (aggregate_id,event_type,payload) VALUES ($1,'TradeProposed',$2)")
        .bind(trade.id).bind(payload).execute(&mut *tx).await.map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok((StatusCode::CREATED, Json(trade)))
}
async fn list_trades(
    State(state): State<AppState>,
    Query(q): Query<TradeQuery>,
) -> Result<Json<Vec<workflow::Trade>>, (StatusCode, String)> {
    let tenant_id = q.tenant_id.unwrap_or_else(|| "local-development".into());
    let limit = q.limit.unwrap_or(50).clamp(1, 100);
    let offset = q.offset.unwrap_or(0).max(0);
    let rows = sqlx::query_as::<_, TradeRow>("SELECT id,seller,buyer,asset,asset_amount,cash_amount,state,besu_tx,request_hash FROM trades WHERE tenant_id=$1 ORDER BY created_at DESC,id DESC LIMIT $2 OFFSET $3")
        .bind(tenant_id).bind(limit).bind(offset).fetch_all(&state.db).await.map_err(internal)?;
    Ok(Json(rows.into_iter().map(Into::into).collect()))
}
#[derive(sqlx::FromRow)]
struct TradeRow {
    id: Uuid,
    seller: String,
    buyer: String,
    asset: String,
    asset_amount: i64,
    cash_amount: i64,
    state: String,
    besu_tx: Option<String>,
    request_hash: String,
}
impl From<TradeRow> for workflow::Trade {
    fn from(r: TradeRow) -> Self {
        Self {
            id: r.id,
            seller: r.seller,
            buyer: r.buyer,
            asset: r.asset,
            asset_amount: r.asset_amount as u64,
            cash_amount: r.cash_amount as u64,
            state: workflow::State::from_db(&r.state),
            besu_tx: r.besu_tx,
        }
    }
}
fn internal<E: std::fmt::Display>(e: E) -> (StatusCode, String) {
    tracing::error!(error=%e,"database operation failed");
    (
        StatusCode::INTERNAL_SERVER_ERROR,
        "internal service error".into(),
    )
}
