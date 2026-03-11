import 'package:dio/dio.dart';

abstract class TokenExchanger {
  Future<String> exchange({
    required String code,
    required String redirectUri,
    required String clientId,
    required String clientSecret,
  });
}

class GitHubTokenExchanger implements TokenExchanger {
  final Dio _dio;

  GitHubTokenExchanger({Dio? dio}) : _dio = dio ?? Dio();

  @override
  Future<String> exchange({
    required String code,
    required String redirectUri,
    required String clientId,
    required String clientSecret,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'https://github.com/login/oauth/access_token',
      data: {
        'client_id': clientId,
        'client_secret': clientSecret,
        'code': code,
        'redirect_uri': redirectUri,
      },
      options: Options(headers: {'Accept': 'application/json'}),
    );

    final data = response.data;
    if (data == null) {
      throw StateError('No response from GitHub');
    }

    final error = data['error'] as String?;
    if (error != null) {
      final errorDescription = data['error_description'] as String? ?? error;
      throw StateError('GitHub OAuth error: $errorDescription');
    }

    final accessToken = data['access_token'] as String?;
    if (accessToken == null) {
      throw StateError('No access token in response');
    }

    return accessToken;
  }
}
