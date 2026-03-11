import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:harbor/providers/accounts_provider.dart';
import 'package:harbor/providers/active_account_provider.dart';
import 'package:harbor/screens/onboarding_screen.dart';
import 'package:harbor/theme/app_theme.dart';
import 'package:harbor/widgets/account_tab_bar.dart';
import 'package:harbor/widgets/context_sidebar.dart';
import 'package:harbor/widgets/title_bar.dart';

class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsProvider);

    return accountsAsync.when(
      data: (accounts) {
        if (accounts.isEmpty) {
          return const OnboardingScreen();
        }
        return _buildMainContent(context, ref, accounts);
      },
      loading: () => _buildLoadingScreen(),
      error: (e, _) => _buildErrorScreen(e.toString()),
    );
  }

  Widget _buildMainContent(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> accounts,
  ) {
    final activeAccount = ref.watch(activeAccountProvider);

    if (activeAccount == null && accounts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(activeAccountProvider.notifier).set(accounts.first);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          const TitleBar(),
          Container(height: 1, color: AppColors.border),
          const AccountTabBar(),
          Container(height: 1, color: AppColors.border),
          Expanded(
            child: Row(
              children: [
                const ContextSidebar(),
                Container(width: 1, color: AppColors.border),
                Expanded(
                  child: activeAccount == null
                      ? _buildNoAccountSelected()
                      : _buildDashboardPlaceholder(activeAccount.login),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading...',
              style: TextStyle(fontSize: 14, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen(String error) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: AppColors.red),
            const SizedBox(height: 16),
            Text(
              'Failed to load',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoAccountSelected() {
    return Center(
      child: Text(
        'Select an account to view PRs',
        style: TextStyle(fontSize: 14, color: AppColors.textMuted),
      ),
    );
  }

  Widget _buildDashboardPlaceholder(String accountLogin) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Dashboard for @$accountLogin',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'PR cards will appear here in Phase 6',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
