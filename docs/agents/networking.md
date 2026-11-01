# Networking, auth and session

Read this before changing `core/network/`, `core/auth/`, `core/storage/`, or the router's auth redirect.

## Dio setup

- One main Dio instance, created in `core/network/api_client.dart`, with timeouts and `AuthInterceptor` attached.
- A second, **plain** Dio instance (no `AuthInterceptor`) is also created in `api_client.dart` and used only for the refresh call. If refresh used the main instance, a 401 on refresh would trigger the interceptor again and loop.
- `AuthInterceptor` adds `Authorization: Bearer <access_token>` to requests.

## Refresh flow (strict)

1. On a 401, call the refresh endpoint **once**, then retry the original request.
2. If refresh fails: clear tokens, set the session to `unauthenticated`, and let the router redirect to `/login`.
3. **Never refresh** when the failing request is the login or refresh endpoint itself.
4. Mark a retried request (`options.extra['retried'] = true`) and never retry it twice.
5. If several requests get a 401 at the same time, they **share one in-flight refresh**: keep a single nullable `Future`, start it if it is null, have everyone `await` it, and clear it when it completes (success or failure). Never start several refresh calls.

## Session state

- `core/auth/session_provider.dart` holds the status: `unknown` (still reading the stored token at startup), `authenticated`, or `unauthenticated`.
- The auth repository/notifier and `AuthInterceptor` **write** it (login, logout, failed refresh). The router and other features only **read** it.
- While `unknown`, the router shows a splash/loading screen. It must not flash `/login` first.
- The router refreshes on session changes (for example `refreshListenable` fed by the session provider). The `GoRouter` is created once, in a provider.
- Avoid circular provider dependencies: the interceptor should receive a small callback or the session notifier, not the whole router or the auth repository.

## Token storage

- Tokens are stored **only** through `TokenStorage` (wraps `flutter_secure_storage`). Never `shared_preferences`.
- `flutter_secure_storage` is not truly secure on web and needs extra setup on some desktop platforms. Treat web/desktop storage as **development only** and never claim otherwise.

## Logging

- Never log tokens, the `Authorization` header, or request/response bodies of auth endpoints.
- If `LogInterceptor` is used, do not log headers, and disable it in release builds. Remove temporary logging when done.

## Config and mock mode

- Base URL, endpoints and `useMockAuth` live **only** in `core/config/app_config.dart`.
- Mock mode is implemented at the **repository layer**, not via an HTTP adapter mock. When `useMockAuth` is true, repository providers return a mock repository subclass (e.g. `MockAuthRepository`) that returns simulated models directly without making HTTP requests.
- `ApiClient` and `AuthInterceptor` remain dedicated strictly to real HTTP network traffic. They are tested independently via hand-made fake adapters in `test/core/network/auth_interceptor_test.dart`.
- Real API repository implementations remain intact and active whenever `useMockAuth` is false.

## Interceptor tests (required)

Use a hand-made fake Dio adapter or fake `TokenStorage`. No mocking packages.

- A 401 triggers exactly one refresh, then retries the original request.
- Concurrent 401s share one refresh.
- A failed refresh clears tokens and sets the session to `unauthenticated`.
- A 401 from the refresh endpoint itself does not loop.
- A request already marked `retried` is not retried again.