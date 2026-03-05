# Harbor — Project Overview

Harbor is a Flutter desktop application that replaces GitHub's web homepage as the primary day-to-day interface for developers managing work across multiple GitHub accounts, organizations, and personal repositories. It targets macOS and Linux.

## The Problem

GitHub's home feed is noisy and poorly suited for developers who work across many organizations. Finding PRs you need to act on — ones you authored, ones awaiting your review — requires navigating multiple pages and contexts. For developers with 3+ orgs, this is a daily friction point.

## What Harbor Does

- Authenticates as one or more GitHub users simultaneously, one tab per account
- Shows a sidebar of all organizations a user belongs to, plus their personal repos
- For each context (personal or org), shows two columns: PRs you authored and PRs where you've been requested as a reviewer
- Auto-refreshes every 5 minutes in the background
- Stores credentials securely in the OS keychain — no passwords, no plain-text tokens

## Target User

A single developer (or small team) who is a member of multiple GitHub organizations, maintains personal projects, and wants a fast desktop-native view of their PR workload without opening a browser.

## Tech Stack

| Layer | Choice |
|-------|--------|
| UI framework | Flutter (desktop, stable) |
| Language | Dart |
| State management | Riverpod |
| GitHub API | GraphQL v4 (`api.github.com/graphql`) |
| Auth | OAuth 2.0 via local loopback server |
| Credential storage | OS keychain via `flutter_secure_storage` |
| HTTP client | `dio` |
| Local cache | In-memory (PR data), `sqflite` (profile data) |
| Target platforms | macOS (arm64 + x86_64), Linux (x86_64) |

## Repository Layout

```
lib/                        # All Dart source
  app.dart                  # MaterialApp + theme
  theme/                    # AppColors, AppTextStyles, ThemeData
  models/                   # Account, Org, PullRequest, DashboardContext
  providers/                # Riverpod providers
  services/                 # GitHub GraphQL, Auth, Keychain
  screens/                  # Onboarding, MainScreen
  widgets/                  # All reusable UI components
macos/                      # macOS runner + entitlements
linux/                      # Linux runner
.agent/                     # Agent context and specs (see below)
```

## Agent Context Files

All specification and design documents live in `.agent/`:

| File | Purpose |
|------|---------|
| `OVERVIEW.md` | This file — project summary and orientation |
| `requirements.md` | Full functional and non-functional requirements |
| `flutter-spec.md` | Widget-by-widget Flutter implementation guide |
| `mockup.html` | Interactive visual reference — open in a browser |
| `decisions.md` | Architecture decision records (ADRs) |

**When starting a new task, read `requirements.md` and `flutter-spec.md` before writing any code.** The flutter-spec defines the widget structure, color tokens, and provider patterns that must be used consistently across the codebase.

## MVP Scope

The MVP ships when these are working end-to-end:

- [ ] OAuth login flow with loopback server
- [ ] Multi-account tab bar
- [ ] Org + personal context sidebar
- [ ] PR columns (authored + review requests) with correct data
- [ ] PR cards with status, review state, comment count, timestamp
- [ ] 5-minute auto-poll
- [ ] Credentials persisted across restarts

Everything else — notifications, issues, CI checks, repo browser, Windows — is explicitly post-MVP.
