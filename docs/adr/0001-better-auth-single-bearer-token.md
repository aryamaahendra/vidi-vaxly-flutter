# Single-Token Bearer Auth with Better Auth

The starter template assumed an `access_token` + `refresh_token` pair with automatic `401` refresh via a secondary `Dio` instance (`POST /auth/refresh`). However, the Vaxly Mobile v1 API uses Better Auth's `bearer()` plugin: `POST /api/auth/sign-in/email` issues a single opaque session token, `GET /api/v1/auth/me` validates the session and hydrates the active user's role and Staff-Facility Assignments, `POST /api/auth/sign-out` revokes the session, and no refresh endpoint exists.

We replace dual-token refresh with single-token bearer session management: `TokenStorage` persists only the Better Auth session token, `SessionNotifier` validates cold-start tokens via `GET /api/v1/auth/me` (enforcing `status == ACTIVE` and `role` in `{STAFF, ADMIN}`), and `AuthInterceptor` clears local storage and transitions the session to `unauthenticated` immediately on any non-auth `401` response.
