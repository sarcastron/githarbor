import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:harbor/models/account.dart';
import 'package:harbor/providers/accounts_provider.dart';
import 'package:harbor/providers/active_account_provider.dart';
import 'package:harbor/theme/app_theme.dart';
import 'package:harbor/widgets/oauth_dialog.dart';

class AccountTabBar extends ConsumerWidget {
  const AccountTabBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsProvider);
    final activeAccount = ref.watch(activeAccountProvider);

    return accountsAsync.when(
      data: (accounts) => _buildTabs(context, ref, accounts, activeAccount),
      loading: () => const SizedBox(
        height: 44,
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      error: (e, _) => SizedBox(
        height: 44,
        child: Center(
          child: Text(
            'Error loading accounts',
            style: TextStyle(color: AppColors.red, fontSize: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs(
    BuildContext context,
    WidgetRef ref,
    List<Account> accounts,
    Account? activeAccount,
  ) {
    return Container(
      height: 44,
      color: AppColors.surface,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: accounts.length,
              separatorBuilder: (context, index) => const SizedBox(width: 2),
              itemBuilder: (context, index) {
                final account = accounts[index];
                final isActive = activeAccount?.id == account.id;
                return _AccountTab(
                  account: account,
                  isActive: isActive,
                  onTap: () {
                    ref.read(activeAccountProvider.notifier).set(account);
                  },
                );
              },
            ),
          ),
          _AddAccountButton(onPressed: () => _showOAuthDialog(context, ref)),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  void _showOAuthDialog(BuildContext context, WidgetRef ref) {
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const OAuthDialog(),
    ).then((token) {
      if (token != null && token.isNotEmpty) {}
    });
  }
}

class _AccountTab extends StatelessWidget {
  final Account account;
  final bool isActive;
  final VoidCallback onTap;

  const _AccountTab({
    required this.account,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isActive ? AppColors.surface2 : Colors.transparent,
            border: isActive
                ? const Border(
                    bottom: BorderSide(color: AppColors.accentBlue, width: 2),
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Avatar(account: account, size: 20),
              const SizedBox(width: 8),
              Text(
                account.login,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  color: isActive ? AppColors.text : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final Account account;
  final double size;

  const _Avatar({required this.account, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface3,
        borderRadius: BorderRadius.circular(size / 2),
      ),
      child: Center(
        child: Text(
          account.initials,
          style: TextStyle(
            fontSize: size * 0.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _AddAccountButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddAccountButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                'Add',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
