use std::net::SocketAddr;

use tonychart_server::{build_app, config::Config, db, scheduled, state::AppState};
use tracing_subscriber::{layer::SubscriberExt, util::SubscriberInitExt};

#[tokio::main]
async fn main() {
    tracing_subscriber::registry()
        .with(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| "tonychart_server=info,tower_http=info".into()),
        )
        .with(tracing_subscriber::fmt::layer())
        .init();

    let cfg = Config::from_env();
    let pool = db::connect_and_migrate(&cfg.database_url)
        .await
        .expect("failed to initialize database");

    let state = AppState::new(pool, cfg.jwt_secret);
    scheduled::spawn_dispatcher(state.clone());
    let app = build_app(state);

    let addr: SocketAddr = format!("{}:{}", cfg.host, cfg.port)
        .parse()
        .expect("invalid HOST:PORT");
    tracing::info!("tonychart-server listening on http://{addr}");

    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("failed to bind TCP listener");
    axum::serve(listener, app).await.expect("server failed");
}
