import 'package:harbor/models/account.dart';
import 'package:harbor/models/dashboard_context.dart';
import 'package:harbor/models/org.dart';
import 'package:harbor/models/pull_request.dart';
import 'package:harbor/services/graphql_client.dart';

class GitHubGraphQLService {
  final GraphQLClient _client;

  GitHubGraphQLService(this._client);

  RateLimitInfo? get lastRateLimit => _client.lastRateLimit;

  factory GitHubGraphQLService.withToken(String token) {
    return GitHubGraphQLService(GitHubGraphQLClient(token));
  }

  Future<Account> fetchViewer() async {
    const query = r'''
      query {
        viewer {
          databaseId
          login
          name
          avatarUrl
          organizations(first: 100) {
            nodes {
              login
              name
              avatarUrl
            }
          }
        }
      }
    ''';

    final data = await _client.query(query);
    final viewer = data['data']['viewer'] as Map<String, dynamic>;
    final orgNodes = viewer['organizations']['nodes'] as List<dynamic>? ?? [];

    return Account(
      id: viewer['databaseId'].toString(),
      login: viewer['login'] as String,
      name: (viewer['name'] as String?) ?? viewer['login'] as String,
      avatarUrl: viewer['avatarUrl'] as String,
      orgs: orgNodes
          .map(
            (o) => Org(
              login: o['login'] as String,
              name: (o['name'] as String?) ?? o['login'] as String,
              avatarUrl: o['avatarUrl'] as String,
            ),
          )
          .toList(),
    );
  }

  Future<List<PullRequest>> fetchMyPrs(DashboardContext context) async {
    final searchQuery = _buildMyPrsQuery(context);
    return _fetchPrs(searchQuery);
  }

  Future<List<PullRequest>> fetchReviewRequests(
    DashboardContext context,
  ) async {
    final searchQuery = _buildReviewRequestsQuery(context);
    return _fetchPrs(searchQuery);
  }

  String _buildMyPrsQuery(DashboardContext context) {
    final scope = switch (context) {
      PersonalContext() => 'user:@me',
      OrgContext(:final org) => 'org:${org.login}',
    };
    return 'is:pr is:open author:@me $scope';
  }

  String _buildReviewRequestsQuery(DashboardContext context) {
    final scope = switch (context) {
      PersonalContext() => 'user:@me',
      OrgContext(:final org) => 'org:${org.login}',
    };
    return 'is:pr is:open review-requested:@me $scope';
  }

  Future<List<PullRequest>> _fetchPrs(String searchQuery) async {
    const query = r'''
      query($q: String!) {
        search(query: $q, type: ISSUE, first: 50) {
          nodes {
            ... on PullRequest {
              number
              title
              url
              isDraft
              state
              repository { nameWithOwner }
              reviews(last: 10) { nodes { state } }
              comments { totalCount }
              updatedAt
              author { login avatarUrl }
            }
          }
        }
      }
    ''';

    final data = await _client.query(query, {'q': searchQuery});
    final nodes = data['data']['search']['nodes'] as List<dynamic>? ?? [];

    return nodes.map((node) {
      final reviewNodes = (node['reviews']?['nodes'] as List<dynamic>?) ?? [];
      final reviewStates = reviewNodes
          .map((r) => r['state'] as String?)
          .toList();

      return PullRequest(
        number: node['number'] as int,
        title: node['title'] as String,
        url: node['url'] as String,
        repoNameWithOwner:
            (node['repository'] as Map<String, dynamic>)['nameWithOwner']
                as String,
        status: _mapPrStatus(
          node['state'] as String,
          node['isDraft'] as bool? ?? false,
        ),
        reviewStatus: _deriveReviewStatus(reviewStates),
        commentCount: (node['comments']?['totalCount'] as int?) ?? 0,
        updatedAt: DateTime.parse(node['updatedAt'] as String),
        authorLogin:
            (node['author'] as Map<String, dynamic>?)?['login'] as String?,
        authorAvatarUrl:
            (node['author'] as Map<String, dynamic>?)?['avatarUrl'] as String?,
      );
    }).toList();
  }

  static PrStatus mapPrStatus(String state, bool isDraft) {
    if (isDraft) return PrStatus.draft;
    return switch (state) {
      'OPEN' => PrStatus.open,
      'MERGED' => PrStatus.merged,
      'CLOSED' => PrStatus.closed,
      _ => PrStatus.open,
    };
  }

  static ReviewStatus deriveReviewStatus(List<String?> reviewStates) {
    if (reviewStates.contains('CHANGES_REQUESTED')) {
      return ReviewStatus.changesRequested;
    }
    if (reviewStates.contains('APPROVED')) {
      return ReviewStatus.approved;
    }
    if (reviewStates.isEmpty) {
      return ReviewStatus.noReviewers;
    }
    return ReviewStatus.awaitingReview;
  }

  PrStatus _mapPrStatus(String state, bool isDraft) =>
      mapPrStatus(state, isDraft);

  ReviewStatus _deriveReviewStatus(List<String?> reviewStates) =>
      deriveReviewStatus(reviewStates);
}
