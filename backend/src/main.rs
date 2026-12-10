use anyhow::{ensure, Context};
use clap::{Parser, Subcommand};
use ecochain_meet_backend::{
    config::{check_meet_url, Config},
    http, store, sweep, App,
};
use sqlx::{postgres::PgPoolOptions, PgPool};
use std::{net::SocketAddr, path::PathBuf, sync::Arc, time::Duration};
use url::Url;
use uuid::Uuid;

#[derive(Parser)]
#[command(version, about)]
struct Cli {
    /// Configuration file.
    #[arg(long, env = "MEET_CONFIG")]
    config: PathBuf,
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Run the server.
    Serve,
    /// Create or update the database schema.
    Migrate,
    #[command(subcommand)]
    Tenant(Tenant),
}

/// Manage tenants.
#[derive(Subcommand)]
enum Tenant {
    Add {
        /// Value of the organization claim in employee tokens.
        #[arg(long)]
        external_id: String,
        #[arg(long)]
        name: String,
        /// Own link domain, for example https://meet.acme.uz
        #[arg(long)]
        public_meet_url: Option<Url>,
        /// Only employees may join meetings of this tenant.
        #[arg(long)]
        no_guests: bool,
    },
}

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env().unwrap_or_else(|_| "info".into()),
        )
        .init();
    let cli = Cli::parse();
    let config = Config::load(&cli.config)?;
    let db = PgPoolOptions::new()
        .max_connections(20)
        .acquire_timeout(Duration::from_secs(5))
        .connect(config.database_url.expose())
        .await
        .context("connecting to the database")?;
    match cli.command {
        Command::Serve => serve(config, db).await,
        Command::Migrate => Ok(store::MIGRATOR.run(&db).await?),
        Command::Tenant(tenant) => add_tenant(&config, &db, tenant).await,
    }
}

async fn serve(config: Config, db: PgPool) -> anyhow::Result<()> {
    let bind = config.http.bind;
    let app = Arc::new(App::new(config, db)?);
    tokio::spawn(sweep::run(app.clone()));
    let listener = tokio::net::TcpListener::bind(bind).await?;
    tracing::info!(address = %listener.local_addr()?, "listening");
    let service = http::router(app).into_make_service_with_connect_info::<SocketAddr>();
    axum::serve(listener, service)
        .with_graceful_shutdown(shutdown())
        .await?;
    Ok(())
}

async fn shutdown() {
    use tokio::signal::unix::{signal, SignalKind};
    let mut terminate = signal(SignalKind::terminate()).expect("SIGTERM handler");
    tokio::select! {
        _ = tokio::signal::ctrl_c() => {}
        _ = terminate.recv() => {}
    }
}

async fn add_tenant(config: &Config, db: &PgPool, tenant: Tenant) -> anyhow::Result<()> {
    let Tenant::Add {
        external_id,
        name,
        public_meet_url,
        no_guests,
    } = tenant;
    if let Some(url) = &public_meet_url {
        check_meet_url(config.mode, url).context("--public-meet-url")?;
    }
    if config.single_tenant {
        let count: i64 = sqlx::query_scalar("SELECT count(*) FROM tenants")
            .fetch_one(db)
            .await?;
        ensure!(count == 0, "this installation has its tenant already");
    }
    let id = Uuid::new_v4();
    sqlx::query(
        "INSERT INTO tenants (id, external_id, name, guests_allowed, public_meet_url)
         VALUES ($1, $2, $3, $4, $5)",
    )
    .bind(id)
    .bind(external_id)
    .bind(name)
    .bind(!no_guests)
    .bind(public_meet_url.map(String::from))
    .execute(db)
    .await?;
    println!("{id}");
    Ok(())
}
