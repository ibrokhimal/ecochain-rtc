//! Routes. Request bodies, codes, tokens and `Authorization` are never logged.

use crate::{
    error::ApiError,
    join,
    limit::{client_ip, Key},
    meetings, App,
};
use axum::{
    body::Bytes,
    extract::{
        rejection::BytesRejection, ConnectInfo, DefaultBodyLimit, MatchedPath, Path, Request, State,
    },
    http::{
        header::{CACHE_CONTROL, WWW_AUTHENTICATE},
        HeaderMap, HeaderValue, StatusCode,
    },
    middleware::{self, Next},
    response::{IntoResponse, Response},
    routing::{delete, get, post},
    Json, Router,
};
use serde::de::DeserializeOwned;
use serde_json::{json, Value};
use std::{
    net::{IpAddr, SocketAddr},
    sync::Arc,
    time::Instant,
};

type Ctx = State<Arc<App>>;
type Peer = ConnectInfo<SocketAddr>;
type Body = Result<Bytes, BytesRejection>;

/// Serve it with `into_make_service_with_connect_info::<SocketAddr>()`.
pub fn router(app: Arc<App>) -> Router {
    Router::new()
        .route("/api/meetings", post(create))
        .route("/api/meetings/join", post(join_meeting))
        .route("/api/meetings/token", post(refresh_token))
        .route("/api/meetings/{id}/link/rotate", post(rotate))
        .route("/api/meetings/{id}/link", delete(revoke))
        .route("/healthz", get(|| async { "ok" }))
        .route("/readyz", get(ready))
        .fallback(|| async { ApiError::NotFound })
        .layer(DefaultBodyLimit::max(16 * 1024))
        .layer(middleware::from_fn(finish))
        .with_state(app)
}

async fn create(State(app): Ctx, headers: HeaderMap, body: Body) -> Result<Response, ApiError> {
    let who = app.oidc.principal(&headers).await?;
    let (id, url) = meetings::create(&app, who, parse(body)?).await?;
    Ok((StatusCode::CREATED, Json(json!({"id": id, "url": url}))).into_response())
}

async fn rotate(
    State(app): Ctx,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<Json<Value>, ApiError> {
    let who = app.oidc.principal(&headers).await?;
    let url = meetings::rotate(&app, who, &id).await?;
    Ok(Json(json!({"url": url})))
}

async fn revoke(
    State(app): Ctx,
    headers: HeaderMap,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let who = app.oidc.principal(&headers).await?;
    meetings::revoke(&app, who, &id).await?;
    Ok(StatusCode::NO_CONTENT)
}

async fn join_meeting(
    State(app): Ctx,
    ConnectInfo(peer): Peer,
    headers: HeaderMap,
    body: Body,
) -> Result<Json<Value>, ApiError> {
    let ip = admit(&app, peer, &headers)?;
    Ok(Json(join::join(&app, ip, &headers, parse(body)?).await?))
}

async fn refresh_token(
    State(app): Ctx,
    ConnectInfo(peer): Peer,
    headers: HeaderMap,
    body: Body,
) -> Result<Json<Value>, ApiError> {
    admit(&app, peer, &headers)?;
    Ok(Json(join::refresh(&app, &headers, parse(body)?).await?))
}

async fn ready(State(app): Ctx) -> StatusCode {
    // Also fails while the schema is missing.
    match sqlx::query("SELECT 1 FROM tenants LIMIT 1")
        .execute(&app.db)
        .await
    {
        Ok(_) => StatusCode::OK,
        Err(_) => StatusCode::SERVICE_UNAVAILABLE,
    }
}

/// Counts the request against its address.
fn admit(app: &App, peer: SocketAddr, headers: &HeaderMap) -> Result<IpAddr, ApiError> {
    // A proxy may add its own header line instead of extending the last one.
    let forwarded: Vec<&str> = headers
        .get_all("x-forwarded-for")
        .iter()
        .map(|v| v.to_str().unwrap_or_default())
        .collect();
    let trusted = &app.config.http.trusted_proxies;
    let ip = client_ip(peer.ip(), &forwarded.join(","), trusted);
    app.limits.hit(Key::Ip(ip), app.config.limits.per_ip)?;
    Ok(ip)
}

fn parse<T: DeserializeOwned>(body: Body) -> Result<T, ApiError> {
    let body = body.map_err(|_| ApiError::BadRequest("unreadable or too large body"))?;
    serde_json::from_slice(&body).map_err(|_| ApiError::BadRequest("invalid JSON body"))
}

/// Response headers and the request log.
async fn finish(request: Request, next: Next) -> Response {
    let started = Instant::now();
    let method = request.method().clone();
    // The template, not the path: paths may carry secrets.
    let route = request.extensions().get::<MatchedPath>().cloned();
    let mut response = next.run(request).await;
    let headers = response.headers_mut();
    headers.insert(CACHE_CONTROL, HeaderValue::from_static("no-store"));
    if response.status() == StatusCode::UNAUTHORIZED {
        let value = HeaderValue::from_static("Bearer");
        response.headers_mut().insert(WWW_AUTHENTICATE, value);
    }
    tracing::info!(
        %method,
        route = route.as_ref().map_or("-", MatchedPath::as_str),
        status = response.status().as_u16(),
        code = response.extensions().get::<ApiError>().map(|e| e.parts().1),
        ms = started.elapsed().as_millis() as u64,
        "request"
    );
    response
}
