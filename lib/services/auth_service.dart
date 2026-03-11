import 'dart:async';
import 'dart:math';

import 'package:harbor/services/browser_launcher.dart';
import 'package:harbor/services/oauth_server.dart';
import 'package:harbor/services/token_exchanger.dart';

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

  static const String _scope = 'read:user read:org repo';

  final OAuthServer _server;
  final BrowserLauncher _browser;
  final TokenExchanger _exchanger;
  final String _clientId;
  final String _clientSecret;

  String? _state;

  AuthService({
    OAuthServer? server,
    BrowserLauncher? browser,
    TokenExchanger? exchanger,
    String? clientId,
    String? clientSecret,
  }) : _server = server ?? LoopbackServer(),
       _browser = browser ?? UrlLauncher(),
       _exchanger = exchanger ?? GitHubTokenExchanger(),
       _clientId = clientId ?? _githubClientId,
       _clientSecret = clientSecret ?? _githubClientSecret;

  String get clientId => _clientId;
  String get clientSecret => _clientSecret;
  int? get port => _server.port;

  String generateAuthUrl(int port, String state) {
    final params = {
      'client_id': _clientId,
      'redirect_uri': 'http://localhost:$port/callback',
      'scope': _scope,
      'state': state,
    };

    final uri = Uri.https('github.com', '/login/oauth/authorize', params);
    return uri.toString();
  }

  String generateRandomState() {
    final random = Random.secure();
    final values = List.generate(
      32,
      (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[random.nextInt(36)],
    );
    return values.join();
  }

  Future<OAuthResult> startOAuthFlow({
    required void Function(OAuthStep) onStepChanged,
  }) async {
    if (_clientId.isEmpty) {
      return OAuthResult.error(
        'GITHUB_CLIENT_ID not set. Run with --dart-define=GITHUB_CLIENT_ID=xxx',
      );
    }

    try {
      onStepChanged(OAuthStep.startingServer);
      final port = await _server.start();

      onStepChanged(OAuthStep.waitingForBrowser);
      _state = generateRandomState();
      final authUrl = generateAuthUrl(port, _state!);
      final launched = await _browser.launch(authUrl);
      if (!launched) {
        await _server.stop();
        return OAuthResult.error('Could not open browser');
      }

      onStepChanged(OAuthStep.waitingForCallback);
      final result = await _server.waitForCallback(_state!);

      onStepChanged(OAuthStep.exchangingToken);
      final token = await _exchanger.exchange(
        code: result.code,
        redirectUri: 'http://localhost:$port/callback',
        clientId: _clientId,
        clientSecret: _clientSecret,
      );

      onStepChanged(OAuthStep.completed);
      await _server.stop();
      return OAuthResult.success(token);
    } catch (e) {
      onStepChanged(OAuthStep.error);
      await _server.stop();
      return OAuthResult.error(e.toString());
    }
  }

  void cancel() {
    _server.stop();
  }
}
