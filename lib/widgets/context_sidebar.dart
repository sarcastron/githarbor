import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:harbor/models/account.dart';
import 'package:harbor/models/dashboard_context.dart';
import 'package:harbor/providers/active_account_provider.dart';
import 'package:harbor/providers/active_context_provider.dart';
import 'package:harbor/theme/app_theme.dart';

class ContextSidebar extends ConsumerWidget {
  const ContextSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeAccount = ref.watch(activeAccountProvider);
    final activeContext = ref.watch(activeContextProvider);

    if (activeAccount == null) {
      return _buildEmptyState();
    }

    return Container(
      width: 220,
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          _buildSectionLabel('CONTEXT'),
          const SizedBox(height: 8),
          _buildContextItem(
            context: const PersonalContext(),
            label: 'Personal',
            subtitle: 'Your repositories',
            icon: Icons.person_outline,
            isActive: activeContext is PersonalContext,
            onTap: () {
              ref
                  .read(activeContextProvider.notifier)
                  .set(const PersonalContext());
            },
          ),
          const SizedBox(height: 16),
          _buildSectionLabel('ORGANIZATIONS'),
          const SizedBox(height: 8),
          Expanded(child: _buildOrgList(activeAccount, activeContext, ref)),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: 220,
      color: AppColors.surface,
      child: Center(
        child: Text(
          'No account selected',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(label, style: AppTextStyles.sectionLabel),
    );
  }

  Widget _buildContextItem({
    required DashboardContext context,
    required String label,
    required String subtitle,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: isActive ? AppColors.surface2 : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.accentBlue : AppColors.surface3,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isActive ? Colors.white : AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isActive ? AppColors.text : AppColors.textMuted,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrgList(
    Account account,
    DashboardContext activeContext,
    WidgetRef ref,
  ) {
    if (account.orgs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'No organizations',
          style: TextStyle(fontSize: 12, color: AppColors.textSubtle),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: account.orgs.length,
      itemBuilder: (context, index) {
        final org = account.orgs[index];
        final orgContext = OrgContext(org);
        final isActive =
            activeContext is OrgContext && activeContext.org.login == org.login;

        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _buildOrgItem(
            orgContext: orgContext,
            isActive: isActive,
            onTap: () {
              ref.read(activeContextProvider.notifier).set(orgContext);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrgItem({
    required OrgContext orgContext,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final org = orgContext.org;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: isActive ? AppColors.surface2 : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.surface3,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    org.initials,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      org.login,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isActive ? AppColors.text : AppColors.textMuted,
                      ),
                    ),
                    if (org.repoCount != null)
                      Text(
                        '${org.repoCount} repos',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSubtle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
