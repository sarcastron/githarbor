import 'dart:io';

class CallbackResult {
  final String code;
  final String state;

  const CallbackResult({required this.code, required this.state});
}

abstract class OAuthServer {
  Future<int> start();
  Future<void> stop();
  Future<CallbackResult> waitForCallback(String expectedState);
  int? get port;
}

class LoopbackServer implements OAuthServer {
  HttpServer? _server;

  @override
  int? get port => _server?.port;

  @override
  Future<int> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return _server!.port;
  }

  @override
  Future<void> stop() async {
    await _server?.close();
    _server = null;
  }

  @override
  Future<CallbackResult> waitForCallback(String expectedState) async {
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

    if (returnedState != expectedState) {
      throw StateError('OAuth state mismatch');
    }

    if (code == null) {
      throw StateError('No authorization code received');
    }

    return CallbackResult(code: code, state: returnedState!);
  }
}
