# Harbor — Flutter Widget Specification
## Companion to: github-dashboard-requirements.md

This document translates the UI mockup into Flutter widget vocabulary. A coding agent should use this as the primary implementation guide, referencing the HTML mockup only for visual intent.

---

## 1. Project Structure

```
lib/
├── main.dart
├── app.dart                        # MaterialApp + theme setup
├── theme/
│   └── app_theme.dart              # ThemeData, colors, text styles
├── models/
│   ├── account.dart                # GitHub account / auth token
│   ├── org.dart                    # GitHub organization
│   ├── pull_request.dart           # PR data model
│   └── dashboard_context.dart      # Personal | Org context union
├── providers/
│   ├── accounts_provider.dart      # List<Account>, persisted
│   ├── active_account_provider.dart
│   ├── active_context_provider.dart
│   └── dashboard_provider.dart     # AsyncNotifier for PR data
├── services/
│   ├── github_graphql_service.dart # All API calls
│   ├── auth_service.dart           # OAuth loopback flow
│   └── keychain_service.dart       # flutter_secure_storage wrapper
├── screens/
│   ├── onboarding_screen.dart      # No accounts empty state
│   └── main_screen.dart            # Root shell with tabs + sidebar
└── widgets/
    ├── account_tab_bar.dart
    ├── context_sidebar.dart
    ├── dashboard_view.dart
    ├── pr_card.dart
    ├── pr_column.dart
    ├── status_badge.dart
    ├── review_badge.dart
    ├── oauth_dialog.dart
    └── empty_pr_state.dart
```

---

## 2. Theme & Design Tokens

### 2.1 `lib/theme/app_theme.dart`

Define all colors as constants. Do not hardcode colors anywhere else in the codebase — always reference these tokens.

```dart
class AppColors {
  // Backgrounds
  static const bg           = Color(0xFF0D1117);
  static const surface      = Color(0xFF161B22);
  static const surface2     = Color(0xFF1C2128);
  static const surface3     = Color(0xFF21262D);

  // Borders
  static const border       = Color(0xFF30363D);
  static const borderSubtle = Color(0xFF21262D);

  // Text
  static const text         = Color(0xFFE6EDF3);
  static const textMuted    = Color(0xFF7D8590);
  static const textSubtle   = Color(0xFF484F58);

  // Semantic
  static const green        = Color(0xFF3FB950);
  static const greenBg      = Color(0x1F3FB950);
  static const red          = Color(0xFFF85149);
  static const redBg        = Color(0x1FF85149);
  static const amber        = Color(0xFFD29922);
  static const amberBg      = Color(0x1FD29922);
  static const gray         = Color(0xFF7D8590);
  static const grayBg       = Color(0x1F7D8590);
  static const purple       = Color(0xFFBC8CFF);
  static const purpleBg     = Color(0x1FBC8CFF);
  static const accentBlue   = Color(0xFF1F6FEB);
  static const accentGreen  = Color(0xFF238636);
}
```

### 2.2 Text Styles

```dart
class AppTextStyles {
  static const mono = TextStyle(fontFamily: 'BerkeleyMono'); // or 'JetBrains Mono'

  static const sectionLabel = TextStyle(
    fontSize: 10, fontWeight: FontWeight.w600,
    letterSpacing: 0.8, color: AppColors.textSubtle,
  );
  static const prRepo = TextStyle(
    fontSize: 11, color: AppColors.textSubtle, fontFamily: 'JetBrainsMono',
  );
  static const prTitle = TextStyle(
    fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.text,
    height: 1.4,
  );
  static const prMeta = TextStyle(fontSize: 11, color: AppColors.textSubtle);
  static const badgeText = TextStyle(fontSize: 11, fontWeight: FontWeight.w600);
  static const timestamp = TextStyle(
    fontSize: 11, color: AppColors.textSubtle, fontFamily: 'JetBrainsMono',
  );
}
```

### 2.3 ThemeData

```dart
ThemeData buildTheme() => ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.bg,
  colorScheme: const ColorScheme.dark(
    surface: AppColors.surface,
    primary: AppColors.accentBlue,
    secondary: AppColors.accentGreen,
  ),
  dividerColor: AppColors.border,
  cardTheme: CardTheme(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: AppColors.border),
    ),
    elevation: 0,
    margin: EdgeInsets.zero,
  ),
  scrollbarTheme: ScrollbarThemeData(
    thickness: WidgetStateProperty.all(4),
    radius: const Radius.circular(2),
    thumbColor: WidgetStateProperty.all(AppColors.border),
  ),
);
```

---

## 3. Data Models

### `lib/models/account.dart`
```dart
class Account {
  final String id;           // GitHub user ID (stable, used as keychain key)
  final String login;        // GitHub username
  final String name;         // Display name
  final String avatarUrl;
  final String accessToken;  // Stored in keychain, not in this object at rest
  final List<Org> orgs;

  // Generate avatar initials: login.substring(0,2).toUpperCase()
}
```

### `lib/models/org.dart`
```dart
class Org {
  final String login;
  final String name;
  final String avatarUrl;
  final int? repoCount;
}
```

### `lib/models/pull_request.dart`
```dart
enum PrStatus { open, draft, merged, closed }
enum ReviewStatus { approved, changesRequested, awaitingReview, noReviewers }

class PullRequest {
  final int number;
  final String title;
  final String url;
  final String repoNameWithOwner;   // e.g. "acme-corp/api-gateway"
  final PrStatus status;
  final ReviewStatus reviewStatus;
  final int commentCount;
  final DateTime updatedAt;
  final String? authorLogin;        // Only populated in review-request column
  final String? authorAvatarUrl;
}
```

### `lib/models/dashboard_context.dart`
```dart
sealed class DashboardContext {
  String get displayName;
  String get subtitle;
  String get avatarLabel;   // 2-char initials
}

class PersonalContext extends DashboardContext { ... }
class OrgContext extends DashboardContext {
  final Org org;
  ...
}
```

---

## 4. Screen: Onboarding

**File:** `lib/screens/onboarding_screen.dart`
**Shown when:** `accountsProvider` returns an empty list.

```
Scaffold
└─ Center
   └─ Column(mainAxisSize: min, spacing: 20)
      ├─ Container(72×72, decoration: BoxDecoration(
      │    color: AppColors.surface2,
      │    border: Border.all(AppColors.border),
      │    borderRadius: 20,
      │  ))
      │  └─ Center(child: Text('⚓', style: fontSize 32))
      │
      ├─ Text('Welcome to Harbor', style: fontSize 22, w600)
      │
      ├─ Text(subtitle, style: textMuted, textAlign: center, maxWidth: 320)
      │
      ├─ FilledButton(
      │    onPressed: () => ref.read(authServiceProvider).startOAuthFlow(),
      │    style: FilledButton.styleFrom(
      │      backgroundColor: AppColors.accentGreen,
      │      padding: EdgeInsets.symmetric(h:22, v:10),
      │      shape: RoundedRectangleBorder(borderRadius: 8),
      │    ),
      │    child: Text('Connect GitHub Account'),
      │  )
      │
      └─ Text('Opens GitHub OAuth in your browser · Token stored in OS keychain',
             style: textSubtle, fontSize 12)
```

---

## 5. Screen: Main Shell

**File:** `lib/screens/main_screen.dart`

This is the root widget once at least one account is authenticated. It owns the account tab bar and composes the sidebar + content area.

```
Scaffold(backgroundColor: AppColors.bg)
└─ Column
   ├─ _TitleBar()                          # macOS-style, 38px tall
   ├─ AccountTabBar()                      # 44px tall
   └─ Expanded
      └─ Row
         ├─ ContextSidebar()              # 220px wide
         └─ Expanded
            └─ DashboardView()            # fills remaining space
```

### 5.1 `_TitleBar` (private widget in main_screen.dart)

```dart
// Height: 38px
// Background: AppColors.surface
// Bottom border: AppColors.borderSubtle

Row(
  children: [
    const SizedBox(width: 14),
    _TrafficLights(),
    const Expanded(
      child: Center(
        child: Text(
          'Harbor — GitHub Dashboard',
          style: TextStyle(
            fontSize: 12, color: AppColors.textSubtle,
            fontFamily: 'JetBrainsMono', letterSpacing: 0.02,
          ),
        ),
      ),
    ),
    const SizedBox(width: 70),  // Balance traffic lights
  ],
)

// _TrafficLights: Row of 3 circles, gap 7px
// Sizes: 12×12 each
// Colors: #FF5F56 (close), #FFBD2E (min), #27C93F (max)
```

---

## 6. Widget: `AccountTabBar`

**File:** `lib/widgets/account_tab_bar.dart`

Do **not** use Flutter's built-in `TabBar` — it won't match the required design. Build a custom widget.

```
Container(
  height: 44,
  color: AppColors.surface,
  decoration: BoxDecoration(
    border: Border(bottom: BorderSide(color: AppColors.border)),
  ),
)
└─ Row(crossAxisAlignment: CrossAxisAlignment.end)
   ├─ SizedBox(width: 12)
   ├─ ...accounts.map((a) => _AccountTab(account: a, isActive: ...))
   ├─ _AddAccountButton()
   └─ Spacer()
```

### `_AccountTab`

```dart
// Active tab styling:
//   background: AppColors.bg
//   border: Border(top, left, right: AppColors.border) — NO bottom border
//   border-radius: top-left 8, top-right 8
//   position: offset 1px down to merge with bottom border

// Inactive tab:
//   background: transparent
//   color: AppColors.textMuted
//   hover: AppColors.surface2

GestureDetector(
  onTap: () => ref.read(activeAccountProvider.notifier).set(account.id),
  child: AnimatedContainer(
    duration: Duration(milliseconds: 150),
    height: 36,
    padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
    decoration: BoxDecoration(
      color: isActive ? AppColors.bg : Colors.transparent,
      borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
      border: isActive ? Border(
        top: BorderSide(color: AppColors.border),
        left: BorderSide(color: AppColors.border),
        right: BorderSide(color: AppColors.border),
      ) : null,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MiniAvatar(label: account.initials, gradient: account.gradient),
        SizedBox(width: 8),
        Text(account.login, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ],
    ),
  ),
)
```

### `_AddAccountButton`

```dart
// 26×26, border-radius 6, dashed border (AppColors.border)
// "+" label, color: textMuted
// hover: accentBlue border + bg rgba(31,111,235,0.08)
// onTap: show OAuthDialog

GestureDetector(
  onTap: () => showDialog(context: context, builder: (_) => OAuthDialog()),
  child: Container(
    width: 26, height: 26,
    margin: EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: AppColors.border, style: BorderStyle.solid),
      // Note: Flutter doesn't support CSS dashed borders natively.
      // Use a CustomPainter with Path.dashPattern or the 'dotted_border' package.
    ),
    child: Center(child: Text('+', style: TextStyle(color: AppColors.textMuted, fontSize: 16))),
  ),
)
```

---

## 7. Widget: `ContextSidebar`

**File:** `lib/widgets/context_sidebar.dart`

```dart
// Width: 220px
// Background: AppColors.surface
// Right border: AppColors.border
// Scrollable with custom scrollbar

Container(
  width: 220,
  decoration: BoxDecoration(
    color: AppColors.surface,
    border: Border(right: BorderSide(color: AppColors.border)),
  ),
  child: Scrollbar(
    child: ListView(
      children: [
        _SidebarSectionLabel('Contexts'),
        _SidebarItem(
          label: 'Personal',
          avatarLabel: account.initials,
          gradient: account.gradient,
          borderRadius: 6,           // personal uses rounded square
          prCount: personalCounts.total,
          hasReviews: personalCounts.reviews > 0,
          isActive: activeContext is PersonalContext,
          onTap: ...,
        ),
        _SidebarSectionLabel('Organizations'),
        ...account.orgs.map((org) => _SidebarItem(
          label: org.login,
          avatarUrl: org.avatarUrl,   // use CachedNetworkImage if available
          avatarLabel: org.initials,
          borderRadius: 6,
          prCount: orgCounts[org.login]?.total ?? 0,
          hasReviews: (orgCounts[org.login]?.reviews ?? 0) > 0,
          isActive: activeContext is OrgContext && activeContext.org.login == org.login,
          onTap: () => ref.read(activeContextProvider.notifier).set(OrgContext(org)),
        )),
      ],
    ),
  ),
)
```

### `_SidebarSectionLabel`

```dart
Padding(
  padding: EdgeInsets.fromLTRB(14, 16, 14, 6),
  child: Text(label.toUpperCase(), style: AppTextStyles.sectionLabel),
)
```

### `_SidebarItem`

```dart
// Active state: left blue border 2px, bg rgba(31,111,235,0.10), text: AppColors.text
// Inactive: transparent bg, text: AppColors.textMuted
// Hover: AppColors.surface2

AnimatedContainer(
  duration: Duration(milliseconds: 120),
  decoration: BoxDecoration(
    color: isActive ? Color(0x1A1F6FEB) : Colors.transparent,
    border: Border(
      left: BorderSide(
        width: 2,
        color: isActive ? AppColors.accentBlue : Colors.transparent,
      ),
    ),
  ),
  child: InkWell(
    onTap: onTap,
    hoverColor: AppColors.surface2,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(
        children: [
          _OrgAvatar(label: avatarLabel, gradient: gradient, radius: 6),
          SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
          _SidebarPrBadge(count: prCount, highlight: hasReviews),
        ],
      ),
    ),
  ),
)
```

### `_SidebarPrBadge`

```dart
// highlight=true: amber bg + amber text
// highlight=false: surface3 bg + textMuted text

Container(
  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 1),
  decoration: BoxDecoration(
    color: highlight ? AppColors.amberBg : AppColors.surface3,
    borderRadius: BorderRadius.circular(10),
  ),
  child: Text(
    '$count',
    style: TextStyle(
      fontSize: 11, fontWeight: FontWeight.w600,
      color: highlight ? AppColors.amber : AppColors.textMuted,
    ),
  ),
)
```

---

## 8. Widget: `DashboardView`

**File:** `lib/widgets/dashboard_view.dart`

```
Column
├─ _DashboardHeader(context, lastRefreshed)    # ~70px
└─ Expanded
   └─ Row
      ├─ Expanded → PrColumn(type: myPrs)
      └─ Expanded → PrColumn(type: reviewRequests)
         // Vertical divider between columns: Container(width:1, color: AppColors.borderSubtle)
```

### `_DashboardHeader`

```dart
Container(
  padding: EdgeInsets.fromLTRB(24, 18, 24, 14),
  decoration: BoxDecoration(
    border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
  ),
  child: Row(
    children: [
      _ContextAvatar(context),          // 36×36 rounded square
      SizedBox(width: 12),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.displayName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          Text(context.subtitle, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
      Spacer(),
      Text(refreshLabel, style: AppTextStyles.timestamp),   // "updated 2m ago · next in 3m"
      SizedBox(width: 8),
      _RefreshButton(onTap: () => ref.invalidate(dashboardProvider(...))),
    ],
  ),
)
```

### `_RefreshButton`

```dart
// 28×28, border-radius 6, border: AppColors.border, bg: surface2
// SVG refresh icon via flutter_svg or Icon(Icons.refresh, size: 14)
// hover: surface3

InkWell(
  onTap: onTap,
  borderRadius: BorderRadius.circular(6),
  hoverColor: AppColors.surface3,
  child: Container(
    width: 28, height: 28,
    decoration: BoxDecoration(
      color: AppColors.surface2,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Icon(Icons.refresh, size: 14, color: AppColors.textMuted),
  ),
)
```

---

## 9. Widget: `PrColumn`

**File:** `lib/widgets/pr_column.dart`

```dart
enum PrColumnType { myPrs, reviewRequests }

// Layout:
Column(
  children: [
    _PrColumnHeader(type: type, count: prs.length),
    Expanded(
      child: switch (prs) {
        [] => EmptyPrState(type: type),
        _  => Scrollbar(
          child: ListView.separated(
            padding: EdgeInsets.all(10),
            itemCount: prs.length,
            separatorBuilder: (_, __) => SizedBox(height: 8),
            itemBuilder: (_, i) => PrCard(pr: prs[i], showAuthor: type == PrColumnType.reviewRequests),
          ),
        ),
      },
    ),
  ],
)
```

### `_PrColumnHeader`

```dart
Container(
  padding: EdgeInsets.fromLTRB(20, 12, 20, 10),
  decoration: BoxDecoration(
    border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
  ),
  child: Row(
    children: [
      Text(
        type == PrColumnType.myPrs ? 'MY OPEN PRS' : 'REVIEW REQUESTS',
        style: AppTextStyles.sectionLabel,
      ),
      SizedBox(width: 8),
      _ColumnCountBadge(count: count, isReview: type == PrColumnType.reviewRequests),
    ],
  ),
)

// _ColumnCountBadge:
//   isReview && count > 0: amberBg bg, amber text
//   otherwise: surface2 bg, textMuted text
```

---

## 10. Widget: `PrCard`

**File:** `lib/widgets/pr_card.dart`

This is the most important widget. Implement it carefully.

```dart
// Full widget tree:

MouseRegion(
  onEnter: (_) => setState(() => _hovered = true),
  onExit:  (_) => setState(() => _hovered = false),
  child: GestureDetector(
    onTap: () => launchUrl(Uri.parse(pr.url)),   // url_launcher
    child: AnimatedContainer(
      duration: Duration(milliseconds: 150),
      transform: _hovered
        ? Matrix4.translationValues(0, -1, 0)
        : Matrix4.identity(),
      decoration: BoxDecoration(
        color: _hovered ? AppColors.surface2 : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _hovered ? AppColors.accentBlue : AppColors.border,
        ),
        boxShadow: _hovered ? [
          BoxShadow(color: Color(0x4D000000), blurRadius: 12, offset: Offset(0,4)),
        ] : [],
      ),
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: repo + PR number
          Row(
            children: [
              Text(pr.repoNameWithOwner, style: AppTextStyles.prRepo),
              Spacer(),
              Text('#${pr.number}', style: AppTextStyles.prRepo),
            ],
          ),
          SizedBox(height: 6),

          // Title (max 2 lines)
          Text(
            pr.title,
            style: AppTextStyles.prTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 8),

          // Badges
          Wrap(
            spacing: 6, runSpacing: 4,
            children: [
              StatusBadge(status: pr.status),
              ReviewBadge(status: pr.reviewStatus),
            ],
          ),

          // Footer divider + meta
          SizedBox(height: 8),
          Container(height: 1, color: AppColors.borderSubtle),
          SizedBox(height: 8),
          Row(
            children: [
              if (showAuthor && pr.authorAvatarUrl != null) ...[
                _MiniAvatar(url: pr.authorAvatarUrl!),
                SizedBox(width: 4),
                Text(pr.authorLogin ?? '', style: AppTextStyles.prMeta),
                SizedBox(width: 10),
              ],
              Icon(Icons.chat_bubble_outline, size: 12, color: AppColors.textSubtle),
              SizedBox(width: 4),
              Text('${pr.commentCount}', style: AppTextStyles.prMeta),
              Spacer(),
              Text(timeago.format(pr.updatedAt), style: AppTextStyles.timestamp),
            ],
          ),
        ],
      ),
    ),
  ),
)
```

---

## 11. Widget: `StatusBadge`

**File:** `lib/widgets/status_badge.dart`

```dart
class StatusBadge extends StatelessWidget {
  final PrStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (status) {
      PrStatus.open   => ('Open',   AppColors.green,  AppColors.greenBg),
      PrStatus.draft  => ('Draft',  AppColors.gray,   AppColors.grayBg),
      PrStatus.merged => ('Merged', AppColors.purple, AppColors.purpleBg),
      PrStatus.closed => ('Closed', AppColors.red,    AppColors.redBg),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          SizedBox(width: 4),
          Text(label, style: AppTextStyles.badgeText.copyWith(color: color)),
        ],
      ),
    );
  }
}
```

---

## 12. Widget: `ReviewBadge`

**File:** `lib/widgets/review_badge.dart`

```dart
class ReviewBadge extends StatelessWidget {
  final ReviewStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (status) {
      ReviewStatus.approved         => ('✓ Approved',          AppColors.green, AppColors.greenBg),
      ReviewStatus.changesRequested => ('✗ Changes Requested', AppColors.red,   AppColors.redBg),
      ReviewStatus.awaitingReview   => ('⏳ Awaiting Review',   AppColors.amber, AppColors.amberBg),
      ReviewStatus.noReviewers      => ('No reviewers',         AppColors.gray,  AppColors.grayBg),
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: AppTextStyles.badgeText.copyWith(color: color)),
    );
  }
}
```

---

## 13. Widget: `EmptyPrState`

**File:** `lib/widgets/empty_pr_state.dart`

```dart
Center(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        type == PrColumnType.myPrs ? '✓' : '👀',
        style: TextStyle(fontSize: 28, color: AppColors.textSubtle.withOpacity(0.4)),
      ),
      SizedBox(height: 8),
      Text(
        type == PrColumnType.myPrs ? 'No open PRs' : 'No review requests',
        style: TextStyle(fontSize: 13, color: AppColors.textSubtle),
      ),
    ],
  ),
)
```

---

## 14. Widget: `OAuthDialog`

**File:** `lib/widgets/oauth_dialog.dart`

Use `showDialog` with `barrierDismissible: false` (user must explicitly cancel).

```dart
// Dialog is NOT a full-screen overlay — it's a centered modal card.
// Width: 400px, no fixed height.

Dialog(
  backgroundColor: AppColors.surface,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(color: AppColors.border),
  ),
  child: Padding(
    padding: EdgeInsets.all(28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Add GitHub Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        SizedBox(height: 6),
        Text(subtitle, style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.5)),
        SizedBox(height: 20),
        _OAuthStepList(currentStep: state.step),  // AnimatedSwitcher on step changes
        SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () { ref.read(authServiceProvider).cancelOAuthFlow(); Navigator.pop(context); },
              child: Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
      ],
    ),
  ),
)
```

### `_OAuthStepList`

Render 4 steps. Each step has a leading indicator and a description.

```dart
// Step indicator states:
//   done:    CircleAvatar(bg: accentGreen, child: Icon(Icons.check, size: 10))
//   active:  CircleAvatar(bg: accentBlue, child: SizedBox(12,12, CircularProgressIndicator(strokeWidth:2)))
//   waiting: CircleAvatar(bg: surface3, border: border, child: Text(stepNum))

// Steps:
// 1. "Starting local callback server on localhost:{port}"
// 2. "Browser opened — authorize Harbor on GitHub"
// 3. "Waiting for callback… Complete auth in your browser"
// 4. "Exchange code for token and store in keychain"
```

---

## 15. State: Providers (Riverpod)

### `accountsProvider`

```dart
@riverpod
class Accounts extends _$Accounts {
  @override
  Future<List<Account>> build() async {
    // Load account IDs from shared_preferences
    // Load tokens from keychain via KeychainService
    // Fetch viewer data from GitHub GraphQL for each
    return accounts;
  }

  Future<void> addAccount(String accessToken) async { ... }
  Future<void> removeAccount(String accountId) async { ... }
}
```

### `dashboardProvider`

```dart
@riverpod
class Dashboard extends _$Dashboard {
  Timer? _pollTimer;

  @override
  Future<DashboardData> build(String accountId, DashboardContext context) async {
    // Cancel old timer on rebuild
    ref.onDispose(() => _pollTimer?.cancel());

    // Start polling
    _pollTimer = Timer.periodic(Duration(minutes: 5), (_) {
      ref.invalidateSelf();
    });

    return _fetchDashboard(accountId, context);
  }

  Future<DashboardData> _fetchDashboard(...) async {
    final service = ref.read(githubGraphqlServiceProvider(accountId));
    final myPrs = await service.fetchMyPrs(context);
    final reviewPrs = await service.fetchReviewRequests(context);
    return DashboardData(myPrs: myPrs, reviewPrs: reviewPrs, fetchedAt: DateTime.now());
  }
}
```

---

## 16. Service: `AuthService`

**File:** `lib/services/auth_service.dart`

```dart
// OAuth loopback flow implementation:

class AuthService {
  Future<String> startOAuthFlow() async {
    // 1. Bind to a random available port
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    final state = _generateRandomState();   // cryptographically random string

    // 2. Open browser
    final authUrl = Uri.https('github.com', '/login/oauth/authorize', {
      'client_id': Env.githubClientId,
      'redirect_uri': 'http://localhost:$port/callback',
      'scope': 'read:user read:org repo',
      'state': state,
    });
    await launchUrl(authUrl);

    // 3. Wait for callback
    final request = await server.first;
    final code = request.uri.queryParameters['code']!;
    final returnedState = request.uri.queryParameters['state']!;
    assert(returnedState == state, 'OAuth state mismatch');

    // 4. Respond to browser
    request.response
      ..statusCode = 200
      ..write('<html><body><h2>Authorization complete. You can close this tab.</h2></body></html>')
      ..close();
    await server.close();

    // 5. Exchange code for token (requires a thin backend proxy to hide client_secret,
    //    OR embed client_secret with awareness it's not fully secure for a personal tool)
    final token = await _exchangeCodeForToken(code);
    return token;
  }
}
```

---

## 17. Key Package Versions (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # State management
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0

  # API
  dio: ^5.4.0                      # HTTP client for GraphQL POST requests

  # Auth & storage
  flutter_secure_storage: ^9.0.0   # OS keychain
  shared_preferences: ^2.2.0       # Non-sensitive prefs (window size, theme)

  # Navigation
  url_launcher: ^6.2.0             # Open PR links + OAuth browser

  # UI utilities
  cached_network_image: ^3.3.0     # Org/user avatars
  timeago: ^3.6.0                  # "2h ago" formatting
  window_manager: ^0.3.8           # Desktop window size/position

dev_dependencies:
  riverpod_generator: ^2.4.0
  build_runner: ^2.4.0
```

---

## 18. GraphQL Service Sketch

**File:** `lib/services/github_graphql_service.dart`

Use `dio` to POST to `https://api.github.com/graphql` with `Authorization: Bearer <token>`.

```dart
// Query 1 — viewer identity (run once on login, cache in SQLite)
const viewerQuery = r'''
query {
  viewer {
    login name avatarUrl databaseId
    organizations(first: 100) {
      nodes { login name avatarUrl }
    }
  }
}
''';

// Query 2 — my open PRs for a context
// searchQuery examples:
//   personal:  "is:pr is:open author:@me user:jdoe"
//   org:       "is:pr is:open author:@me org:acme-corp"

const myPrsQuery = r'''
query($q: String!) {
  search(query: $q, type: ISSUE, first: 50) {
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
''';

// Query 3 — review requests
// searchQuery: "is:pr is:open review-requested:@me org:acme-corp"
// Same shape as Query 2

// ReviewStatus derivation from raw review nodes:
PrReviewStatus _deriveReviewStatus(List<String> reviewStates) {
  if (reviewStates.contains('CHANGES_REQUESTED')) return ReviewStatus.changesRequested;
  if (reviewStates.contains('APPROVED')) return ReviewStatus.approved;
  if (reviewStates.isEmpty) return ReviewStatus.noReviewers;
  return ReviewStatus.awaitingReview;
}
```

---

## 19. Notes for the Coding Agent

1. **No `Form` widgets needed** — the app has no text input forms except potentially a PAT fallback field. Use `TextField` directly if needed.
2. **Window minimum size** — set in `main.dart` via `window_manager`:
   ```dart
   await windowManager.setMinimumSize(Size(900, 600));
   ```
3. **Scrollbar behavior on desktop** — Flutter desktop shows scrollbars differently than mobile. Always wrap scrollable lists in `Scrollbar(...)` explicitly and set `thumbVisibility: true`.
4. **`MouseRegion` for hover** — Flutter desktop does not apply hover styles automatically. Every interactive widget that needs hover state must be wrapped in `MouseRegion`.
5. **`AnimatedContainer` for transitions** — use `duration: Duration(milliseconds: 150)` for all hover/active state changes. Do not use `setState` with manual color logic where `AnimatedContainer` can handle it.
6. **Avatar fallback** — if `avatarUrl` is null or fails to load, fall back to a `Container` with a gradient background and initials text. `CachedNetworkImage` has an `errorWidget` builder for this.
7. **`dart-define` for secrets** — the GitHub OAuth `client_id` should be passed via `--dart-define=GITHUB_CLIENT_ID=xxx` at build time, not hardcoded. Access via `const String.fromEnvironment('GITHUB_CLIENT_ID')`.
8. **GraphQL error handling** — GitHub GraphQL returns HTTP 200 even for errors; always check `data['errors']` in the response body, not just the HTTP status code.
9. **Rate limit headers** — parse `X-RateLimit-Remaining` and `X-RateLimit-Reset` from response headers on every API call and surface a warning in the UI when remaining < 100.
10. **macOS entitlements** — the OAuth flow requires network access. Ensure `macos/Runner/DebugProfile.entitlements` and `Release.entitlements` include:
    ```xml
    <key>com.apple.security.network.client</key><true/>
    <key>com.apple.security.network.server</key><true/>
    ```
    The server entitlement is required for the loopback HTTP server during OAuth.
