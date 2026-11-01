# Networking, auth and session

Read this before changing `core/network/`, `core/auth/`, `core/storage/`, or the router's auth redirect.

## Dio setup

- One main Dio instance, created in `core/network/api_client.dart`, with timeouts and `AuthInterceptor` attached.
- Single-token Better Auth bearer authentication: no secondary refresh client and no token refresh loops.
- `AuthInterceptor` adds `Authorization: Bearer <session_token>` to all authenticated requests (skipping `/api/auth/sign-in/email`).

## 401 Unauthorized handling (strict)

1. On any 401 response from a non-sign-in/non-sign-out endpoint, `AuthInterceptor` clears `TokenStorage` once.
2. Concurrent 401 errors are deduplicated via a shared in-flight wipe Future so storage is cleared once and `onAuthFailed` fires once.
3. The session transitions to `unauthenticated`, causing the router to redirect to `/login`.
4. Requests to `/api/auth/sign-in/email` or `/api/auth/sign-out` returning 401 do not trigger session wipe callbacks.

## Session state machine

`core/auth/session_provider.dart` models a sealed four-state lifecycle:

```
unknown --(no stored token)--> unauthenticated
unknown --(GET /api/v1/auth/me -> 200, ACTIVE + STAFF|ADMIN)--> authenticated(user)
unknown --(GET /api/v1/auth/me -> 401/403 or role==GUARDIAN or status!=ACTIVE)--> [sign-out + wipe] -> unauthenticated
unknown --(GET /api/v1/auth/me -> network/timeout error)--> bootError(message) [stays on Splash with Retry / Sign Out]
```

- While `unknown`, the router shows the splash screen. It must not flash `/login` first.
- If cold start encounters a transient network failure (`bootError`), the token is preserved in storage and the splash screen displays Retry and Sign Out actions.
- The auth repository/notifier and `AuthInterceptor` **write** session state. The router and other features only **read** it.
- The router refreshes on session changes (`refreshListenable` fed by `sessionProvider`). The `GoRouter` is created once in a provider.

## Token storage

- The single Better Auth session token is stored **only** through `TokenStorage` (wraps `flutter_secure_storage`). Never `shared_preferences`.
- `flutter_secure_storage` is not truly secure on web and needs extra setup on some desktop platforms. Treat web/desktop storage as **development only** and never claim otherwise.

## Logging

- Never log tokens, the `Authorization` header, or request/response bodies of auth endpoints.
- If `LogInterceptor` is used, do not log headers, and disable it in release builds. Remove temporary logging when done.

## Config and mock mode

- Base URL, endpoints, and `useMockAuth` live **only** in `core/config/app_config.dart`.
- `API_BASE_URL` defaults to `http://localhost:3099` via `String.fromEnvironment`.
- `USE_MOCK_AUTH` defaults to `false` via `bool.fromEnvironment`.
- When `useMockAuth` is true, repository providers return mock implementations directly without making HTTP calls.
- `ApiClient` and `AuthInterceptor` remain dedicated strictly to real HTTP network traffic and are tested via `FakeHttpClientAdapter` in `test/core/network/auth_interceptor_test.dart`.

## Interceptor tests (required)

Use `FakeHttpClientAdapter` and `FakeTokenStorage`. No mocking packages.

- Attaches `Authorization: Bearer <token>` to regular endpoints.
- Omits `Authorization` header for `/api/auth/sign-in/email`.
- Clears stored token on non-auth 401 and calls `onAuthFailed`.
- Deduplicates concurrent 401 callbacks.
- Does not clear token on 401 from sign-in endpoint.
