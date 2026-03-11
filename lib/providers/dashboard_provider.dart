import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:harbor/models/pull_request.dart';
import 'package:harbor/models/dashboard_context.dart';
import 'package:harbor/models/account.dart';
import 'package:harbor/services/github_graphql_service.dart';
import 'package:harbor/services/graphql_client.dart';
import 'package:harbor/providers/accounts_provider.dart';

part 'dashboard_provider.g.dart';

class DashboardData {
  final List<PullRequest> myPrs;
  final List<PullRequest> reviewRequests;

  const DashboardData({required this.myPrs, required this.reviewRequests});
}

@riverpod
class Dashboard extends _$Dashboard {
  Timer? _pollTimer;

  @override
  Future<DashboardData> build(Account account, DashboardContext context) async {
    ref.onDispose(() {
      _pollTimer?.cancel();
    });

    final data = await _fetchDashboard(account, context);
    _startPolling(account, context);
    return data;
  }

  Future<DashboardData> _fetchDashboard(
    Account account,
    DashboardContext context,
  ) async {
    final accountsNotifier = ref.read(accountsProvider.notifier);
    final token = await accountsNotifier.getToken(account.id);

    if (token == null) {
      throw Exception('No token found for account ${account.login}');
    }

    final client = GitHubGraphQLClient(token);
    final service = GitHubGraphQLService(client);

    final results = await Future.wait([
      service.fetchMyPrs(context),
      service.fetchReviewRequests(context),
    ]);

    return DashboardData(myPrs: results[0], reviewRequests: results[1]);
  }

  void _startPolling(Account account, DashboardContext context) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(minutes: 5), (_) async {
      try {
        final data = await _fetchDashboard(account, context);
        state = AsyncData(data);
      } catch (e) {
        // Keep existing data on poll failure
      }
    });
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchDashboard(account, context));
  }
}
