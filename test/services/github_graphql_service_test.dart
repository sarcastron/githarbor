import 'package:flutter_test/flutter_test.dart';
import 'package:harbor/models/dashboard_context.dart';
import 'package:harbor/models/org.dart';
import 'package:harbor/models/pull_request.dart';
import 'package:harbor/services/github_graphql_service.dart';
import 'package:harbor/services/graphql_client.dart';
import 'package:mocktail/mocktail.dart';

class MockGraphQLClient extends Mock implements GraphQLClient {}

void main() {
  late MockGraphQLClient mockClient;
  late GitHubGraphQLService service;

  setUpAll(() {
    registerFallbackValue('');
    registerFallbackValue(<String, dynamic>{});
  });

  setUp(() {
    mockClient = MockGraphQLClient();
    service = GitHubGraphQLService(mockClient);
  });

  void mockQueryResponse(Map<String, dynamic> response) {
    when(
      () => mockClient.query(any(), any()),
    ).thenAnswer((_) async => response);
  }

  group('fetchViewer', () {
    test('parses response correctly', () async {
      mockQueryResponse({
        'data': {
          'viewer': {
            'databaseId': 12345,
            'login': 'jdoe',
            'name': 'John Doe',
            'avatarUrl': 'https://avatars.githubusercontent.com/u/12345',
            'organizations': {
              'nodes': [
                {
                  'login': 'acme-corp',
                  'name': 'Acme Corporation',
                  'avatarUrl': 'https://avatars.githubusercontent.com/o/1',
                },
              ],
            },
          },
        },
      });

      final result = await service.fetchViewer();

      expect(result.id, '12345');
      expect(result.login, 'jdoe');
      expect(result.name, 'John Doe');
      expect(result.avatarUrl, 'https://avatars.githubusercontent.com/u/12345');
      expect(result.orgs, hasLength(1));
      expect(result.orgs.first.login, 'acme-corp');
      expect(result.initials, 'JD');
    });

    test('handles null name by falling back to login', () async {
      mockQueryResponse({
        'data': {
          'viewer': {
            'databaseId': 12345,
            'login': 'jdoe',
            'name': null,
            'avatarUrl': 'https://avatars.githubusercontent.com/u/12345',
            'organizations': {'nodes': []},
          },
        },
      });

      final result = await service.fetchViewer();

      expect(result.name, 'jdoe');
    });

    test('handles empty organizations list', () async {
      mockQueryResponse({
        'data': {
          'viewer': {
            'databaseId': 12345,
            'login': 'jdoe',
            'name': 'John Doe',
            'avatarUrl': 'https://avatars.githubusercontent.com/u/12345',
            'organizations': {'nodes': []},
          },
        },
      });

      final result = await service.fetchViewer();

      expect(result.orgs, isEmpty);
    });
  });

  group('fetchMyPrs', () {
    test('builds correct query for PersonalContext', () async {
      mockQueryResponse({
        'data': {
          'search': {'nodes': []},
        },
      });

      await service.fetchMyPrs(const PersonalContext());

      final captured =
          verify(() => mockClient.query(any(), captureAny())).captured.single
              as Map<String, dynamic>;
      expect(captured['q'], contains('author:@me'));
      expect(captured['q'], contains('user:@me'));
    });

    test('builds correct query for OrgContext', () async {
      mockQueryResponse({
        'data': {
          'search': {'nodes': []},
        },
      });

      final org = const Org(
        login: 'acme-corp',
        name: 'Acme',
        avatarUrl: 'https://...',
      );
      await service.fetchMyPrs(OrgContext(org));

      final captured =
          verify(() => mockClient.query(any(), captureAny())).captured.single
              as Map<String, dynamic>;
      expect(captured['q'], contains('author:@me'));
      expect(captured['q'], contains('org:acme-corp'));
    });

    test('parses PR response correctly', () async {
      mockQueryResponse({
        'data': {
          'search': {
            'nodes': [
              {
                'number': 42,
                'title': 'Add feature',
                'url': 'https://github.com/acme/repo/pull/42',
                'isDraft': false,
                'state': 'OPEN',
                'repository': {'nameWithOwner': 'acme/repo'},
                'reviews': {
                  'nodes': [
                    {'state': 'APPROVED'},
                  ],
                },
                'comments': {'totalCount': 5},
                'updatedAt': '2024-01-15T10:30:00Z',
                'author': {
                  'login': 'contributor',
                  'avatarUrl': 'https://avatars.githubusercontent.com/u/99',
                },
              },
            ],
          },
        },
      });

      final result = await service.fetchMyPrs(const PersonalContext());

      expect(result, hasLength(1));
      final pr = result.first;
      expect(pr.number, 42);
      expect(pr.title, 'Add feature');
      expect(pr.url, 'https://github.com/acme/repo/pull/42');
      expect(pr.repoNameWithOwner, 'acme/repo');
      expect(pr.status, PrStatus.open);
      expect(pr.reviewStatus, ReviewStatus.approved);
      expect(pr.commentCount, 5);
    });
  });

  group('fetchReviewRequests', () {
    test('builds correct query for PersonalContext', () async {
      mockQueryResponse({
        'data': {
          'search': {'nodes': []},
        },
      });

      await service.fetchReviewRequests(const PersonalContext());

      final captured =
          verify(() => mockClient.query(any(), captureAny())).captured.single
              as Map<String, dynamic>;
      expect(captured['q'], contains('review-requested:@me'));
      expect(captured['q'], contains('user:@me'));
    });

    test('builds correct query for OrgContext', () async {
      mockQueryResponse({
        'data': {
          'search': {'nodes': []},
        },
      });

      final org = const Org(
        login: 'acme-corp',
        name: 'Acme',
        avatarUrl: 'https://...',
      );
      await service.fetchReviewRequests(OrgContext(org));

      final captured =
          verify(() => mockClient.query(any(), captureAny())).captured.single
              as Map<String, dynamic>;
      expect(captured['q'], contains('review-requested:@me'));
      expect(captured['q'], contains('org:acme-corp'));
    });
  });

  group('mapPrStatus', () {
    test('returns draft when isDraft is true', () {
      expect(GitHubGraphQLService.mapPrStatus('OPEN', true), PrStatus.draft);
    });

    test('returns open for OPEN state', () {
      expect(GitHubGraphQLService.mapPrStatus('OPEN', false), PrStatus.open);
    });

    test('returns merged for MERGED state', () {
      expect(
        GitHubGraphQLService.mapPrStatus('MERGED', false),
        PrStatus.merged,
      );
    });

    test('returns closed for CLOSED state', () {
      expect(
        GitHubGraphQLService.mapPrStatus('CLOSED', false),
        PrStatus.closed,
      );
    });

    test('returns open for unknown state', () {
      expect(GitHubGraphQLService.mapPrStatus('UNKNOWN', false), PrStatus.open);
    });
  });

  group('deriveReviewStatus', () {
    test('returns changesRequested when CHANGES_REQUESTED present', () {
      expect(
        GitHubGraphQLService.deriveReviewStatus([
          'APPROVED',
          'CHANGES_REQUESTED',
        ]),
        ReviewStatus.changesRequested,
      );
    });

    test('returns approved when APPROVED present', () {
      expect(
        GitHubGraphQLService.deriveReviewStatus(['APPROVED']),
        ReviewStatus.approved,
      );
    });

    test('returns noReviewers when empty', () {
      expect(
        GitHubGraphQLService.deriveReviewStatus([]),
        ReviewStatus.noReviewers,
      );
    });

    test('returns awaitingReview for other states', () {
      expect(
        GitHubGraphQLService.deriveReviewStatus(['COMMENTED']),
        ReviewStatus.awaitingReview,
      );
    });

    test('handles null values in list', () {
      expect(
        GitHubGraphQLService.deriveReviewStatus([null, 'COMMENTED']),
        ReviewStatus.awaitingReview,
      );
    });
  });

  group('lastRateLimit', () {
    test('exposes client rate limit', () {
      final rateLimit = RateLimitInfo(
        remaining: 4500,
        resetTime: DateTime.fromMillisecondsSinceEpoch(1705312800000),
      );
      when(() => mockClient.lastRateLimit).thenReturn(rateLimit);

      expect(service.lastRateLimit, same(rateLimit));
    });
  });
}
