import 'package:dio/dio.dart';

class RateLimitInfo {
  final int remaining;
  final DateTime resetTime;

  const RateLimitInfo({required this.remaining, required this.resetTime});

  bool get isLow => remaining < 100;
}

abstract class GraphQLClient {
  Future<Map<String, dynamic>> query(
    String query, [
    Map<String, dynamic>? variables,
  ]);

  RateLimitInfo? get lastRateLimit;
}

class GitHubGraphQLClient implements GraphQLClient {
  final Dio _dio;
  RateLimitInfo? _lastRateLimit;

  GitHubGraphQLClient(String token)
    : _dio = Dio(
        BaseOptions(
          baseUrl: 'https://api.github.com',
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/vnd.github.v4+json',
          },
        ),
      );

  @override
  RateLimitInfo? get lastRateLimit => _lastRateLimit;

  @override
  Future<Map<String, dynamic>> query(
    String query, [
    Map<String, dynamic>? variables,
  ]) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/graphql',
      // ignore: use_null_aware_elements
      data: {'query': query, if (variables != null) 'variables': variables},
    );

    _updateRateLimit(response);

    if (response.data == null) {
      throw Exception('GitHub API returned null response');
    }

    final errors = response.data!['errors'] as List<dynamic>?;
    if (errors != null && errors.isNotEmpty) {
      final message = errors.first['message'] ?? 'Unknown GraphQL error';
      throw Exception('GitHub API error: $message');
    }

    return response.data!;
  }

  void _updateRateLimit(Response response) {
    final headers = response.headers;
    final remaining = headers.value('x-ratelimit-remaining');
    final reset = headers.value('x-ratelimit-reset');

    if (remaining != null && reset != null) {
      _lastRateLimit = RateLimitInfo(
        remaining: int.tryParse(remaining) ?? 0,
        resetTime: DateTime.fromMillisecondsSinceEpoch(
          (int.tryParse(reset) ?? 0) * 1000,
        ),
      );
    }
  }
}
