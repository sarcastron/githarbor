# GitHub Dashboard — Flutter Desktop App
## MVP Requirements Document

---

## 1. Overview

A Flutter desktop application that replaces GitHub's web homepage as the primary day-to-day interface for developers managing work across multiple GitHub accounts, organizations, and personal repositories. The MVP targets macOS and Linux.

The core problem: GitHub's home feed is noisy and poorly suited for developers who need a fast, structured view of their PR workload across many orgs.

---

## 2. Goals & Non-Goals

### Goals
- Authenticate as one or more GitHub users simultaneously
- Show a per-user dashboard scoped to their personal repos and each of their organizations
- Surface PR workload clearly: PRs you authored, PRs awaiting your review
- Auto-refresh data on a fixed 5-minute interval
- Store credentials securely in the OS keychain

### Non-Goals (post-MVP)
- GitHub notifications / inbox
- Issue tracking
- CI/CD check details
- GitHub Projects or Milestones
- Mobile or web targets
- Webhook-based real-time updates
- Repo browsing or code viewing

---

## 3. Target Platform

| Platform | Status |
|----------|--------|
| macOS (arm64 + x86_64) | MVP target |
| Linux (x86_64) | MVP target |
| Windows | Post-MVP |

Flutter Desktop is stable on macOS and Linux as of Flutter 3.x. Window chrome will use the native platform frame.

---

## 4. Authentication

### 4.1 Flow
OAuth 2.0 via a GitHub OAuth App (not a GitHub App installation). The desktop app cannot use a browser-embedded redirect, so it uses a **local loopback server** flow:

1. App starts a temporary HTTP server on a random available port (e.g. `localhost:52341`)
2. App registers the callback URL as `http://localhost` in the OAuth App settings (GitHub allows loopback IPs/localhost for OAuth)
3. User clicks "Add Account" — app opens the system browser to:
   `https://github.com/login/oauth/authorize?client_id=XXX&redirect_uri=http://localhost:52341/callback&scope=...&state=RANDOM_STATE`
4. After GitHub auth, browser redirects to `localhost:52341/callback?code=XXX&state=XXX`
5. App's loopback server receives the code, exchanges it for an access token via `POST https://github.com/login/oauth/access_token`
6. Token is stored in the OS keychain via `flutter_secure_storage`
7. Loopback server shuts down

### 4.2 Required OAuth Scopes
| Scope | Reason |
|-------|--------|
| `read:user` | Fetch user profile, avatar, username |
| `read:org` | List organizations the user belongs to |
| `repo` | Read PR data on private repos |

### 4.3 Multi-Account
- Multiple accounts can be authenticated simultaneously
- Each account is stored as a separate keychain entry keyed by GitHub user ID
- Accounts persist across app restarts
- User can remove an account (revokes local token, does not revoke OAuth grant)

---

## 5. Navigation & Layout

### 5.1 Top-Level Structure

```
┌─────────────────────────────────────────────────────────┐
│  [User Tab 1]  [User Tab 2]  [+]                        │  ← Account tab bar
├──────────────┬──────────────────────────────────────────┤
│              │                                          │
│   Sidebar    │           Main Content Area             │
│              │                                          │
│  ● Personal  │                                          │
│  ○ Org A     │                                          │
│  ○ Org B     │                                          │
│  ○ Org C     │                                          │
│              │                                          │
└──────────────┴──────────────────────────────────────────┘
```

### 5.2 Account Tab Bar
- Sits at the very top of the window
- Each tab shows: GitHub avatar (small, circular) + username
- Active tab is highlighted
- `[+]` button at the end opens the "Add Account" OAuth flow
- Switching tabs switches the entire sidebar + content context to that user

### 5.3 Sidebar (per active user)
- Fixed width, ~220px
- Top entry: **Personal** (that user's own repos)
- Below: one entry per GitHub Organization the user is a member of, sorted alphabetically
- Each entry shows the org avatar + org name
- Active context is highlighted
- Sidebar is scrollable if org count exceeds viewport

### 5.4 Main Content Area
- Renders the **Dashboard** for the currently selected context (Personal or an Org)
- Dashboard layout described in Section 6

---

## 6. Dashboard View

Each context (Personal or Org) renders the same dashboard layout with data scoped to that context.

### 6.1 Layout

```
┌─────────────────────────────────────────────────────────┐
│  [Context Name + Avatar]              [↻ Last refreshed]│
├────────────────────────┬────────────────────────────────┤
│   My Open PRs          │   Review Requests              │
│   ─────────────────    │   ─────────────────            │
│   [PR Card]            │   [PR Card]                    │
│   [PR Card]            │   [PR Card]                    │
│   [PR Card]            │   [PR Card]                    │
│                        │                                │
└────────────────────────┴────────────────────────────────┘
```

Two equal columns:
- **Left:** PRs authored by the current user that are open (scoped to this org or personal repos)
- **Right:** PRs where the current user has been requested as a reviewer

### 6.2 PR Card

Each PR renders as a card with:

| Field | Detail |
|-------|--------|
| **Repo name** | `org/repo` or `user/repo`, subtle text |
| **PR title** | Primary text, truncated at 2 lines |
| **PR number** | `#1234`, muted |
| **Status badge** | `Open` / `Draft` / `Merged` / `Closed` — color coded |
| **Review status** | `Approved` (green) / `Changes Requested` (red) / `Review Pending` (yellow) / `No reviewers` (muted) |
| **Comment count** | 💬 count |
| **Last activity** | Relative timestamp, e.g. "2h ago" |
| **Author avatar** | Small circular avatar (relevant on review column) |

Clicking a PR card opens it in the system browser via `url_launcher`.

### 6.3 Status Badge Colors
| Status | Color |
|--------|-------|
| Open | Green |
| Draft | Gray |
| Merged | Purple |
| Closed | Red |
| Approved | Green |
| Changes Requested | Red |
| Awaiting Review | Yellow/Amber |

---

## 7. Data & API Strategy

### 7.1 GitHub GraphQL API (v4)

Use the **GitHub GraphQL API** (`https://api.github.com/graphql`) rather than REST v3. GraphQL allows fetching PR status, review state, and org membership in far fewer round trips.

Key queries needed:

**1. Viewer identity + org membership**
```graphql
query {
  viewer {
    login
    name
    avatarUrl
    organizations(first: 100) {
      nodes { login name avatarUrl }
    }
  }
}
```

**2. My open PRs (scoped to org or personal)**
```graphql
query($searchQuery: String!) {
  search(query: $searchQuery, type: ISSUE, first: 50) {
    nodes {
      ... on PullRequest {
        number title url isDraft state
        repository { nameWithOwner }
        reviews(last: 10) { nodes { state } }
        comments { totalCount }
        updatedAt
      }
    }
  }
}
```
Search query string for org: `is:pr is:open author:@me org:ORG_NAME`
Search query string for personal: `is:pr is:open author:@me user:USERNAME`

**3. Review requests**
```graphql
# Search query: is:pr is:open review-requested:@me org:ORG_NAME
```
Same shape as above.

### 7.2 Caching

- In-memory cache per account+context
- Cache TTL: 5 minutes (aligns with polling interval)
- On app foreground / manual refresh: force invalidate cache
- Stale data is shown with a "last updated X ago" label while refetch is in progress

### 7.3 Polling
- A background `Timer.periodic` per authenticated account fires every 5 minutes
- Polls all contexts for that account (viewer query + PR queries for each org)
- Results are pushed into the app state; UI updates reactively
- Timer is cancelled when an account is removed

### 7.4 Rate Limits
- GitHub GraphQL API: 5,000 points/hour per token
- Each polling cycle (all orgs for one user): estimated ~10–20 points depending on org count
- At 5-min intervals with 12 orgs: well within limits
- App should surface a warning if a 403/rate-limit response is received

---

## 8. State Management

Use **Riverpod** (recommended for Flutter) or **Bloc** — either works. Riverpod is suggested for its simplicity with async data + caching patterns.

Key providers:
- `accountsProvider` — list of authenticated accounts (persisted)
- `activeAccountProvider` — currently selected tab
- `activeContextProvider` — Personal or selected Org
- `dashboardProvider(accountId, contextId)` — async PR data for a given account+context, auto-refreshed

---

## 9. Persistence & Security

| Data | Storage |
|------|---------|
| OAuth access tokens | OS Keychain via `flutter_secure_storage` |
| User profile cache (avatar, login, orgs) | Local SQLite via `drift` or `sqflite` |
| PR data cache | In-memory only (not persisted to disk) |
| App preferences (theme, window size) | `shared_preferences` |

No tokens or sensitive data are written to plain files or logs.

---

## 10. Flutter Package Dependencies

| Package | Purpose |
|---------|---------|
| `flutter_secure_storage` | OS keychain for token storage |
| `riverpod` / `flutter_riverpod` | State management |
| `graphql_flutter` or `dio` | GitHub GraphQL API calls |
| `url_launcher` | Open PR links in system browser |
| `shared_preferences` | App preferences |
| `sqflite` or `drift` | Local cache for profile data |
| `window_manager` | Window size/position persistence on desktop |
| `timeago` | Relative timestamps ("2h ago") |
| `cached_network_image` | Avatar image caching |

---

## 11. Error States

| Scenario | Behavior |
|----------|----------|
| No accounts added | Full-screen empty state with "Add Account" CTA |
| OAuth flow cancelled/failed | Toast error, loopback server cleaned up |
| API request failed (network) | Show stale data + "Could not refresh" banner |
| Rate limit hit | Warning banner with time until reset |
| Token revoked / 401 | Account marked as "needs re-auth", prompt shown |
| Org with 0 PRs | Empty state per column: "No open PRs" |

---

## 12. Non-Functional Requirements

| Requirement | Target |
|-------------|--------|
| Cold start to usable UI | < 2 seconds |
| PR data load (cached) | Instant (in-memory) |
| PR data load (network) | < 3 seconds on reasonable connection |
| Memory footprint | < 150MB at rest |
| macOS minimum version | macOS 12 Monterey |
| Linux minimum | Ubuntu 22.04 / equivalent glibc |
| Window minimum size | 900×600px |
| Accessibility | Keyboard navigable, VoiceOver/screen reader labels on interactive elements |

---

## 13. Out of Scope for MVP (Future Roadmap)

- Notifications / GitHub inbox
- Issues view
- CI/CD check statuses on PR cards
- Repo browser
- Search across repos
- Inline PR review / commenting
- GitHub Actions run status
- Watched repos feed
- Windows support
- System tray integration
- Push notifications

---

## 14. Open Questions (Pre-Build)

1. **OAuth App registration** — needs a GitHub OAuth App created with `http://localhost` as an allowed callback. Client ID can be bundled; client secret must not be in the binary. Consider a lightweight proxy or PKCE flow if secret exposure is a concern.
2. **Personal vs. org scoping** — the GraphQL search API scopes by `org:NAME` or `user:NAME`. Confirm behavior for repos that are forks or transferred between personal/org contexts.
3. **Large org counts** — users with 50+ orgs will need a scrollable or searchable sidebar. Pagination on the `organizations` query may be needed.
