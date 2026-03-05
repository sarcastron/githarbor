# AGENTS.md - Harbor GitHub Dashboard

This document provides guidance for AI coding agents working on this Flutter desktop application.

## Project Overview

Harbor is a Flutter desktop app for managing GitHub PRs across multiple accounts and organizations. It targets macOS and Linux. Read `.agent/requirements.md` and `.agent/flutter-spec.md` before writing any code.

## Build/Lint/Test Commands

### Setup
```bash
flutter pub get
```

### Build
```bash
# macOS (debug)
flutter run -d macos

# macOS (release)
flutter build macos

# Linux (debug)
flutter run -d linux

# Linux (release)
flutter build linux
```

### Lint & Analyze
```bash
flutter analyze
dart analyze
```

### Test
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/path/to/test_file.dart

# Run specific test by name
flutter test test/path/to/test_file.dart --name "testName"

# Run with coverage
flutter test --coverage
```

### Code Generation (Riverpod)
```bash
dart run build_runner build --delete-conflicting-outputs
dart run build_runner watch
```

## Code Style Guidelines

### Imports
```dart
// Order: SDK → packages → relative imports
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import 'package:harbor/theme/app_theme.dart';
import 'package:harbor/models/pull_request.dart';

import '../services/github_graphql_service.dart';
```

### Formatting
- Use `dart format .` before committing
- Max line length: 80 characters
- Use trailing commas in multi-line parameter lists and collections
- Prefer single quotes for strings, double quotes only for nested quotes

### Types
- Always specify types for public APIs and function parameters
- Use `final` for variables that aren't reassigned
- Use `const` constructors where possible
- Prefer `sealed class` for union types (e.g., `DashboardContext`)
- Use Dart 3 pattern matching with `switch` expressions

```dart
// Good
final PullRequest pr;
const Duration refreshInterval = Duration(minutes: 5);

// Pattern matching
final (label, color, bg) = switch (status) {
  PrStatus.open   => ('Open', AppColors.green, AppColors.greenBg),
  PrStatus.draft  => ('Draft', AppColors.gray, AppColors.grayBg),
  PrStatus.merged => ('Merged', AppColors.purple, AppColors.purpleBg),
  PrStatus.closed => ('Closed', AppColors.red, AppColors.redBg),
};
```

### Naming Conventions
- Files: `snake_case.dart` (e.g., `pull_request.dart`, `pr_card.dart`)
- Classes: `PascalCase` (e.g., `PullRequest`, `PrCard`)
- Variables/functions: `camelCase` (e.g., `fetchMyPrs`, `activeAccount`)
- Constants: `camelCase` for private, `PascalCase` for public (e.g., `AppColors.green`)
- Private members: prefix with `_` (e.g., `_hovered`, `_fetchDashboard`)
- Providers: `xxxProvider` (e.g., `accountsProvider`, `dashboardProvider`)

### Widget Structure
- Prefer stateless widgets with Riverpod for state
- Use `ConsumerWidget` or `ConsumerStatefulWidget` when reading providers
- Extract reusable widgets to separate files in `lib/widgets/`
- Use `const` constructors for widgets without mutable state

```dart
class PrCard extends ConsumerWidget {
  const PrCard({
    super.key,
    required this.pr,
    this.showAuthor = false,
  });

  final PullRequest pr;
  final bool showAuthor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ...
  }
}
```

### Color Tokens
**Never hardcode colors.** Always reference `AppColors` from `lib/theme/app_theme.dart`:

```dart
// Good
Container(color: AppColors.surface)
Text('Hello', style: TextStyle(color: AppColors.textMuted))

// Bad
Container(color: Color(0xFF161B22))
Text('Hello', style: TextStyle(color: Color(0xFF7D8590)))
```

### Error Handling
- Use Riverpod's `AsyncValue` for loading/error states
- Check GraphQL `data['errors']` array (GitHub returns HTTP 200 for errors)
- Surface network errors with user-friendly messages
- Handle rate limiting: warn when `X-RateLimit-Remaining` < 100

```dart
// Provider pattern
@riverpod
class Dashboard extends _$Dashboard {
  @override
  Future<DashboardData> build(String accountId, DashboardContext context) async {
    try {
      return await _fetchDashboard(accountId, context);
    } on DioException catch (e) {
      throw Exception('Failed to load PRs: ${e.message}');
    }
  }
}
```

### Desktop-Specific Patterns
- Wrap scrollable content in `Scrollbar(...)` with `thumbVisibility: true`
- Use `MouseRegion` for hover states (Flutter desktop doesn't auto-apply hover)
- Use `AnimatedContainer` with `duration: Duration(milliseconds: 150)` for transitions
- Set minimum window size via `window_manager`:
  ```dart
  await windowManager.setMinimumSize(Size(900, 600));
  ```

### Security
- Store OAuth tokens only in `flutter_secure_storage` (OS keychain)
- Never log tokens or write them to files
- Pass secrets via `--dart-define` at build time, not hardcoded:
  ```bash
  flutter build macos --dart-define=GITHUB_CLIENT_ID=xxx
  ```
  Access: `const String.fromEnvironment('GITHUB_CLIENT_ID')`

### GraphQL Queries
- Use `dio` to POST to `https://api.github.com/graphql`
- Always include `Authorization: Bearer <token>` header
- Parse `X-RateLimit-Remaining` and `X-RateLimit-Reset` headers

### Key Dependencies
- `flutter_riverpod` + `riverpod_annotation`: State management
- `dio`: HTTP client for GraphQL
- `flutter_secure_storage`: Token storage
- `url_launcher`: Open PRs in browser
- `window_manager`: Desktop window control
- `cached_network_image`: Avatar caching
- `timeago`: Relative timestamps

### Testing
- Place tests in `test/` mirroring `lib/` structure
- Use `flutter_test` for widget tests
- Mock providers with `ProviderScope` overrides
- Test error states, loading states, and edge cases

### Commit Messages
- Use conventional commits: `feat:`, `fix:`, `refactor:`, `docs:`, `test:`
- Reference issues when applicable

## Project Structure
```
lib/
├── main.dart
├── app.dart
├── theme/app_theme.dart
├── models/
├── providers/
├── services/
├── screens/
└── widgets/
```

## Pre-Commit Checklist
1. Run `flutter analyze` — no errors or warnings
2. Run `flutter test` — all tests pass
3. Run `dart format .` — code is formatted
4. Check no hardcoded colors or secrets
5. Verify all colors reference `AppColors.*`
