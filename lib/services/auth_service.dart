import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';

enum OAuthStep {
  idle,
  startingServer,
  waitingForBrowser,
  waitingForCallback,
  exchangingToken,
  completed,
  error,
}

class OAuthResult {
  final String accessToken;
  final String? error;

  const OAuthResult.success(this.accessToken) : error = null;
  const OAuthResult.error(this.error) : accessToken = '';
}

class AuthService {
  static const String _githubClientId = String.fromEnvironment(
    'GITHUB_CLIENT_ID',
    defaultValue: '',
  );

  static const String _githubClientSecret = String.fromEnvironment(
    'GITHUB_CLIENT_SECRET',
    defaultValue: '',
  );

  static const String _redirectPath = '/callback';
  static const String _scope = 'read:user read:org repo';

  HttpServer? _server;
  String? _state;

  String get clientId => _githubClientId;
  String get clientSecret => _githubClientSecret;
  int? get port => _server?.port;

  String get _redirectUri {
    if (_server == null) {
      throw StateError('Server not started');
    }
    return 'http://localhost:${_server!.port}$_redirectPath';
  }

  Future<int> startServer() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return _server!.port;
  }

  Future<void> stopServer() async {
    await _server?.close();
    _server = null;
  }

  String generateAuthUrl(int port) {
    _state = _generateRandomState();
    final params = {
      'client_id': _githubClientId,
      'redirect_uri': 'http://localhost:$port$_redirectPath',
      'scope': _scope,
      'state': _state!,
    };

    final uri = Uri.https('github.com', '/login/oauth/authorize', params);
    return uri.toString();
  }

  Future<OAuthResult> startOAuthFlow({
    required void Function(OAuthStep) onStepChanged,
  }) async {
    if (_githubClientId.isEmpty) {
      return OAuthResult.error(
        'GITHUB_CLIENT_ID not set. Run with --dart-define=GITHUB_CLIENT_ID=xxx',
      );
    }

    try {
      onStepChanged(OAuthStep.startingServer);
      final port = await startServer();

      onStepChanged(OAuthStep.waitingForBrowser);
      final authUrl = generateAuthUrl(port);
      final launched = await launchUrl(Uri.parse(authUrl));
      if (!launched) {
        await stopServer();
        return OAuthResult.error('Could not open browser');
      }

      onStepChanged(OAuthStep.waitingForCallback);
      final code = await _waitForCallback();

      onStepChanged(OAuthStep.exchangingToken);
      final token = await _exchangeCodeForToken(code);

      onStepChanged(OAuthStep.completed);
      await stopServer();
      return OAuthResult.success(token);
    } catch (e) {
      onStepChanged(OAuthStep.error);
      await stopServer();
      return OAuthResult.error(e.toString());
    }
  }

  Future<String> _waitForCallback() async {
    if (_server == null) {
      throw StateError('Server not started');
    }

    final request = await _server!.first;
    final uri = request.uri;

    final returnedState = uri.queryParameters['state'];
    final code = uri.queryParameters['code'];

    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.html
      ..write('''
        <!DOCTYPE html>
        <html>
        <head><title>Harbor - Authentication</title></head>
        <body style="background:#0d1117;color:#e6edf3;font-family:system-ui;display:flex;align-items:center;justify-content:center;height:100vh;margin:0">
          <div style="text-align:center">
            <h2 style="color:#3fb950">Authorization complete!</h2>
            <p style="color:#7d8590">You can close this tab and return to Harbor.</p>
          </div>
        </body>
        </html>
      ''');
    await request.response.close();

    if (returnedState != _state) {
      throw StateError('OAuth state mismatch');
    }

    if (code == null) {
      throw StateError('No authorization code received');
    }

    return code;
  }

  Future<String> _exchangeCodeForToken(String code) async {
    final dio = Dio();

    final response = await dio.post<Map<String, dynamic>>(
      'https://github.com/login/oauth/access_token',
      data: {
        'client_id': _githubClientId,
        'client_secret': _githubClientSecret,
        'code': code,
        'redirect_uri': _redirectUri,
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

  String _generateRandomState() {
    final random = List.generate(
      32,
      (_) =>
          'abcdefghijklmnopqrstuvwxyz0123456789'[DateTime.now()
                  .microsecondsSinceEpoch %
              36],
    ).join();
    return random;
  }

  void cancel() {
    stopServer();
  }
}
