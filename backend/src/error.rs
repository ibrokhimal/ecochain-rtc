//! Errors of the public API: `{"error":{"code":"...","message":"..."}}`.

use axum::{
    http::{header::RETRY_AFTER, StatusCode},
    response::{IntoResponse, Response},
    Json,
};
use serde_json::json;

/// Apps act on [`ApiError::code`]; the message is for developers.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ApiError {
    BadRequest(&'static str),
    NameRequired,
    LoginRequired,
    Forbidden,
    NotFound,
    LinkNotFound,
    NotStarted,
    LinkExpired,
    MeetingEnded,
    /// Seconds to wait.
    RateLimited(u64),
    RtcUnavailable,
    /// Keys of the login system could not be fetched.
    AuthUnavailable,
    Internal,
}

impl ApiError {
    pub fn parts(self) -> (StatusCode, &'static str, &'static str) {
        use StatusCode as S;
        match self {
            Self::BadRequest(message) => (S::BAD_REQUEST, "bad_request", message),
            Self::NameRequired => (S::BAD_REQUEST, "name_required", "a valid name is required"),
            Self::LoginRequired => (S::UNAUTHORIZED, "login_required", "sign in required"),
            Self::Forbidden => (S::FORBIDDEN, "forbidden", "no access"),
            Self::NotFound => (S::NOT_FOUND, "not_found", "not found"),
            Self::LinkNotFound => (S::NOT_FOUND, "link_not_found", "unknown link"),
            Self::NotStarted => (S::CONFLICT, "not_started", "the meeting has not started"),
            Self::LinkExpired => (S::GONE, "link_expired", "the link expired or was revoked"),
            Self::MeetingEnded => (S::GONE, "meeting_ended", "the meeting is over"),
            Self::RateLimited(_) => (S::TOO_MANY_REQUESTS, "rate_limited", "too many requests"),
            Self::RtcUnavailable => (
                S::SERVICE_UNAVAILABLE,
                "rtc_unavailable",
                "the RTC server is unavailable",
            ),
            Self::AuthUnavailable => (
                S::SERVICE_UNAVAILABLE,
                "auth_unavailable",
                "the login system is unavailable",
            ),
            Self::Internal => (S::INTERNAL_SERVER_ERROR, "internal", "internal error"),
        }
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        let (status, code, message) = self.parts();
        let body = Json(json!({"error": {"code": code, "message": message}}));
        let mut response = (status, body).into_response();
        if let Self::RateLimited(seconds) = self {
            response.headers_mut().insert(RETRY_AFTER, seconds.into());
        }
        // For the request log.
        response.extensions_mut().insert(self);
        response
    }
}

impl From<sqlx::Error> for ApiError {
    fn from(error: sqlx::Error) -> Self {
        tracing::error!(%error, "database error");
        Self::Internal
    }
}
