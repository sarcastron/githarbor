# Harbor — Architecture Decision Records

Decisions are recorded here so future contributors (and agents) understand *why* choices were made, not just *what* was chosen. Do not reverse a decision without adding a new ADR superseding it.

---

## ADR-001 — Flutter for Desktop UI

**Status:** Accepted

**Decision:** Use Flutter as the UI framework targeting macOS and Linux desktop.

**Reasoning:**
- Single codebase covers both macOS and Linux with native rendering
- Flutter desktop is stable as of Flutter 3.x on both targets
- Dart's strong typing and hot reload make iterative UI development fast
- The project is also an intentional exercise in learning Flutter — this is a feature, not a constraint

**Alternatives considered:**
- **Electron / Tauri** — familiar for web-native developers but produces heavier binaries and has weaker desktop UX idioms
- **Swift/AppKit** — macOS only, would require a separate Linux implementation
- **Qt (via Dart FFI)** — unnecessary complexity

**Consequences:**
- Must handle Flutter Desktop-specific patterns (MouseRegion for hover, explicit Scrollbar, window_manager for sizing)
- macOS entitlements must be configured manually for network + loopback server access
- Windows support is straightforward to add post-MVP since Flutter already targets it

---

## ADR-002 — GitHub GraphQL API v4 over REST v3

**Status:** Accepted

**Decision:** Use the GitHub GraphQL API (`https://api.github.com/graphql`) for all data fetching, not the REST v3 API.

**Reasoning:**
- A single GraphQL query can fetch PR status, review state, comment count, and org membership simultaneously — REST requires 3–5 separate calls for the same data
- The search API (`type: ISSUE`, `is:pr`) makes scoping PRs by org or user trivial via the query string
- Significantly lower rate limit consumption per polling cycle (~10–20 points vs 50–100+ REST calls)
- Response shape maps cleanly to the app's data models

**Alternatives considered:**
- **REST v3** — simpler to reason about individually but requires many more round trips and has a lower rate limit ceiling for complex queries

**Consequences:**
- All queries must be maintained as GraphQL strings in `github_graphql_service.dart`
- GitHub GraphQL returns HTTP 200 even for errors — always check `data['errors']` in the response body
- The `dio` HTTP client is used directly (POST with JSON body) rather than a dedicated GraphQL client, keeping dependencies lighter

---

## ADR-003 — Riverpod for State Management

**Status:** Accepted

**Decision:** Use Riverpod (with code generation via `riverpod_annotation`) as the state management solution.

**Reasoning:**
- First-class support for async data (`AsyncNotifier`, `FutureProvider`) with built-in loading/error states
- `ref.invalidateSelf()` makes the 5-minute polling pattern clean — the timer simply invalidates the provider, which re-fetches automatically
- `ref.onDispose()` handles timer cleanup without lifecycle boilerplate
- Compile-time safety via generated providers — no string-based lookups
- Well-suited for the parametric provider pattern needed here: `dashboardProvider(accountId, context)`

**Alternatives considered:**
- **Bloc/Cubit** — more explicit but significantly more boilerplate for async data patterns
- **Provider (the package)** — predecessor to Riverpod, lacks the async ergonomics
- **GetX** — too opinionated, mixes concerns

**Consequences:**
- Requires `build_runner` code generation step (`dart run build_runner build`)
- All providers live in `lib/providers/` and must use the `@riverpod` annotation pattern
- Agents should not use `ChangeNotifier` or `setState` for anything shared — keep local UI state (hover, focus) in `StatefulWidget`, everything else in providers

---

## ADR-004 — OAuth 2.0 with Local Loopback Server

**Status:** Accepted

**Decision:** Implement GitHub OAuth using a temporary local HTTP server on a random loopback port to receive the callback, rather than a custom URL scheme or embedded webview.

**Reasoning:**
- Flutter Desktop cannot intercept custom URL schemes (`harbor://callback`) without platform-specific configuration on both macOS and Linux
- An embedded webview would require `webview_flutter` with desktop support, which is less mature and adds significant complexity
- The loopback approach is an RFC-compliant OAuth pattern (RFC 8252 — OAuth 2.0 for Native Apps) that GitHub explicitly supports — `http://localhost` is an allowed redirect URI
- A random port avoids conflicts with other running services

**Alternatives considered:**
- **Custom URL scheme** — requires Info.plist registration on macOS and `.desktop` file changes on Linux; fragile and OS-specific
- **Embedded webview** — poor desktop UX, heavier dependency, less mature on Linux
- **Personal Access Token (PAT) only** — simpler but worse UX; kept as a potential fallback, not primary flow

**Consequences:**
- `HttpServer.bind(InternetAddress.loopbackIPv4, 0)` is used to get a random available port
- macOS entitlements must include `com.apple.security.network.server` for the loopback server to bind
- The OAuth client secret must not be compiled into the binary for a publicly distributed app — use a thin backend proxy or `--dart-define` for personal/private use
- The auth flow blocks on `server.first` — show the `OAuthDialog` with a progress indicator while waiting

---

## ADR-005 — OS Keychain for Token Storage

**Status:** Accepted

**Decision:** Store all OAuth access tokens in the OS keychain via `flutter_secure_storage`. No tokens are written to disk, logs, or `shared_preferences`.

**Reasoning:**
- Access tokens grant full repo read access — they must be treated as secrets
- `flutter_secure_storage` uses Keychain on macOS and libsecret (or kernel keyring) on Linux
- Negligible performance overhead for the read-on-startup pattern used here

**Alternatives considered:**
- **Plain file on disk** — unacceptable for security
- **`shared_preferences`** — stored in plaintext plist/JSON on disk, unacceptable
- **In-memory only** — would require re-authentication on every app launch

**Consequences:**
- Tokens are keyed by GitHub user ID (stable, numeric) — `token_<user_id>`
- On Linux, `libsecret` must be available on the host system (`libsecret-1-dev` package). This should be noted in the README
- Token removal on account logout must explicitly call `flutter_secure_storage.delete()` — it is not automatic

---

## ADR-006 — In-Memory Cache for PR Data

**Status:** Accepted

**Decision:** PR data (the dashboard content) is cached in-memory only and is not persisted to disk between sessions. User profile and org data (avatars, org list) is persisted to SQLite via `sqflite`.

**Reasoning:**
- PR data is time-sensitive — stale PR state from a previous session is misleading and potentially worse than showing a loading state
- The 5-minute polling interval means data is never more than 5 minutes old within a session
- Persisting PR data adds schema migration complexity for minimal user benefit
- Profile/org data (avatars, org membership) changes rarely and is worth persisting to avoid a network call on every launch

**Alternatives considered:**
- **Persist everything to SQLite** — over-engineered for PR data; org/profile data persistence is sufficient
- **No persistence at all** — would cause a visible loading flash on every launch even for stable data like org lists and avatars

**Consequences:**
- Cold launch will show a loading state in the PR columns until the first API response (~1–3 seconds)
- The `DashboardData` model does not need to be serializable
- The `sqflite` schema only needs tables for `accounts` and `orgs` — keep it minimal

---

## ADR-007 — `dio` as HTTP Client (No Dedicated GraphQL Client)

**Status:** Accepted

**Decision:** Use `dio` for all HTTP communication rather than a dedicated GraphQL client package like `graphql_flutter` or `ferry`.

**Reasoning:**
- GitHub GraphQL is accessed via a single POST endpoint with a JSON body — it does not require subscriptions, fragments cache normalization, or other features that justify a full GraphQL client
- `graphql_flutter` is primarily designed for Flutter widget integration (Query/Mutation widgets) which conflicts with the Riverpod provider pattern used here
- `dio` is already best-in-class for interceptors, retry logic, and header management — everything needed for auth token injection and rate limit header parsing
- Fewer dependencies, simpler mental model

**Alternatives considered:**
- **`graphql_flutter`** — heavy, widget-centric API that fights against Riverpod
- **`ferry`** — code-generated, type-safe, but significant setup overhead for a project with only 3 queries
- **`http` (dart:io)** — too low-level; lacks interceptors needed for auth headers

**Consequences:**
- GraphQL queries are plain Dart strings in `github_graphql_service.dart`
- A `dio` interceptor handles `Authorization: Bearer <token>` injection for all requests
- A second interceptor parses `X-RateLimit-Remaining` and `X-RateLimit-Reset` response headers and notifies a `rateLimitProvider` when remaining drops below 100
- HTTP 200 with `data.errors` in the body must be treated as a GraphQL error — the service layer checks this explicitly before returning data
