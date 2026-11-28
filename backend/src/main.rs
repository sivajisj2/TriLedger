mod workflow;

use axum::{extract::State, http::StatusCode, routing::{get, post}, Json, Router};
use serde::{Deserialize, Serialize};
use std::{net::SocketAddr, sync::{Arc, Mutex}};
use uuid::Uuid;

#[derive(Clone, Default)] struct AppState { trades: Arc<Mutex<Vec<workflow::Trade>>> }
#[derive(Deserialize)] struct CreateRequest { seller: String, buyer: String, asset: String, asset_amount: u64, cash_amount: u64 }
#[derive(Serialize)] struct Health { status: &'static str, service: &'static str }

#[tokio::main]
async fn main() {
    tracing_subscriber::fmt().json().with_env_filter("info").init();
    let state = AppState::default();
    let app = Router::new().route("/health", get(|| async { Json(Health { status:"ok", service:"triledger-api" }) }))
        .route("/api/v1/trades", post(create_trade).get(list_trades)).with_state(state);
    let addr: SocketAddr = "0.0.0.0:8080".parse().expect("static socket address");
    let listener = tokio::net::TcpListener::bind(addr).await.expect("bind API listener");
    axum::serve(listener, app).await.expect("serve API");
}

async fn create_trade(State(state): State<AppState>, Json(req): Json<CreateRequest>) -> (StatusCode, Json<workflow::Trade>) {
    let mut trades = state.trades.lock().expect("trade lock");
    let trade = workflow::Trade { id: Uuid::new_v4(), seller:req.seller, buyer:req.buyer, asset:req.asset,
        asset_amount:req.asset_amount, cash_amount:req.cash_amount, state:workflow::State::Proposed, besu_tx:None };
    trades.push(trade.clone()); (StatusCode::CREATED, Json(trade))
}
async fn list_trades(State(state): State<AppState>) -> Json<Vec<workflow::Trade>> { Json(state.trades.lock().expect("trade lock").clone()) }
