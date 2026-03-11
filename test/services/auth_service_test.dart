import 'package:flutter_test/flutter_test.dart';
import 'package:harbor/services/auth_service.dart';
import 'package:harbor/services/browser_launcher.dart';
import 'package:harbor/services/oauth_server.dart';
import 'package:harbor/services/token_exchanger.dart';
import 'package:mocktail/mocktail.dart';

class MockOAuthServer extends Mock implements OAuthServer {}

class MockBrowserLauncher extends Mock implements BrowserLauncher {}

class MockTokenExchanger extends Mock implements TokenExchanger {}

void main() {
  late MockOAuthServer mockServer;
  late MockBrowserLauncher mockBrowser;
  late MockTokenExchanger mockExchanger;
  late AuthService authService;

  const testClientId = 'test-client-id';
  const testClientSecret = 'test-client-secret';

  setUp(() {
    mockServer = MockOAuthServer();
    mockBrowser = MockBrowserLauncher();
    mockExchanger = MockTokenExchanger();
    authService = AuthService(
      server: mockServer,
      browser: mockBrowser,
      exchanger: mockExchanger,
      clientId: testClientId,
      clientSecret: testClientSecret,
    );
  });

  group('generateAuthUrl', () {
    test('includes client_id parameter', () {
      final url = authService.generateAuthUrl(54321, 'test-state');

      expect(url, contains('client_id=$testClientId'));
    });

    test('includes redirect_uri with port', () {
      final url = authService.generateAuthUrl(54321, 'test-state');
      final decoded = Uri.decodeComponent(url);

      expect(decoded, contains('redirect_uri=http://localhost:54321/callback'));
    });

    test('includes scope parameter', () {
      final url = authService.generateAuthUrl(54321, 'test-state');
      final decoded = Uri.decodeQueryComponent(url);

      expect(decoded, contains('scope=read:user read:org repo'));
    });

    test('includes state parameter', () {
      final url = authService.generateAuthUrl(54321, 'my-state-123');

      expect(url, contains('state=my-state-123'));
    });

    test('uses github.com host', () {
      final url = authService.generateAuthUrl(54321, 'test-state');

      final uri = Uri.parse(url);
      expect(uri.host, 'github.com');
      expect(uri.path, '/login/oauth/authorize');
    });
  });

  group('generateRandomState', () {
    test('returns 32 character string', () {
      final state = authService.generateRandomState();

      expect(state.length, 32);
    });

    test('returns alphanumeric string', () {
      final state = authService.generateRandomState();

      expect(RegExp(r'^[a-z0-9]+$').hasMatch(state), isTrue);
    });

    test('returns different values on successive calls', () {
      final state1 = authService.generateRandomState();
      final state2 = authService.generateRandomState();

      expect(state1, isNot(equals(state2)));
    });
  });

  group('startOAuthFlow', () {
    test('returns error when client_id is empty', () async {
      final service = AuthService(
        server: mockServer,
        browser: mockBrowser,
        exchanger: mockExchanger,
        clientId: '',
        clientSecret: testClientSecret,
      );

      final steps = <OAuthStep>[];
      final result = await service.startOAuthFlow(onStepChanged: steps.add);

      expect(result.error, contains('GITHUB_CLIENT_ID not set'));
      expect(result.accessToken, isEmpty);
    });

    test('calls step callbacks in correct order on success', () async {
      when(() => mockServer.start()).thenAnswer((_) async => 54321);
      when(() => mockBrowser.launch(any())).thenAnswer((_) async => true);
      when(() => mockServer.waitForCallback(any())).thenAnswer(
        (_) async =>
            const CallbackResult(code: 'test-code', state: 'test-state'),
      );
      when(
        () => mockExchanger.exchange(
          code: any(named: 'code'),
          redirectUri: any(named: 'redirectUri'),
          clientId: any(named: 'clientId'),
          clientSecret: any(named: 'clientSecret'),
        ),
      ).thenAnswer((_) async => 'test-token');
      when(() => mockServer.stop()).thenAnswer((_) async {});

      final steps = <OAuthStep>[];
      final result = await authService.startOAuthFlow(onStepChanged: steps.add);

      expect(
        steps,
        containsAll([
          OAuthStep.startingServer,
          OAuthStep.waitingForBrowser,
          OAuthStep.waitingForCallback,
          OAuthStep.exchangingToken,
          OAuthStep.completed,
        ]),
      );

      expect(result.accessToken, 'test-token');
      expect(result.error, isNull);
    });

    test('returns error when browser fails to open', () async {
      when(() => mockServer.start()).thenAnswer((_) async => 54321);
      when(() => mockBrowser.launch(any())).thenAnswer((_) async => false);
      when(() => mockServer.stop()).thenAnswer((_) async {});

      final steps = <OAuthStep>[];
      final result = await authService.startOAuthFlow(onStepChanged: steps.add);

      expect(result.error, contains('Could not open browser'));
      expect(result.accessToken, isEmpty);
      verify(() => mockServer.stop()).called(1);
    });

    test('returns error when state mismatch', () async {
      when(() => mockServer.start()).thenAnswer((_) async => 54321);
      when(() => mockBrowser.launch(any())).thenAnswer((_) async => true);
      when(
        () => mockServer.waitForCallback(any()),
      ).thenThrow(StateError('OAuth state mismatch'));
      when(() => mockServer.stop()).thenAnswer((_) async {});

      final steps = <OAuthStep>[];
      final result = await authService.startOAuthFlow(onStepChanged: steps.add);

      expect(result.error, contains('state mismatch'));
      expect(result.accessToken, isEmpty);
      expect(steps.last, OAuthStep.error);
    });

    test('returns error when token exchange fails', () async {
      when(() => mockServer.start()).thenAnswer((_) async => 54321);
      when(() => mockBrowser.launch(any())).thenAnswer((_) async => true);
      when(() => mockServer.waitForCallback(any())).thenAnswer(
        (_) async =>
            const CallbackResult(code: 'test-code', state: 'test-state'),
      );
      when(
        () => mockExchanger.exchange(
          code: any(named: 'code'),
          redirectUri: any(named: 'redirectUri'),
          clientId: any(named: 'clientId'),
          clientSecret: any(named: 'clientSecret'),
        ),
      ).thenThrow(StateError('Token exchange failed'));
      when(() => mockServer.stop()).thenAnswer((_) async {});

      final steps = <OAuthStep>[];
      final result = await authService.startOAuthFlow(onStepChanged: steps.add);

      expect(result.error, contains('Token exchange failed'));
      expect(result.accessToken, isEmpty);
      expect(steps.last, OAuthStep.error);
    });

    test('passes correct parameters to exchanger', () async {
      when(() => mockServer.start()).thenAnswer((_) async => 54321);
      when(() => mockBrowser.launch(any())).thenAnswer((_) async => true);
      when(() => mockServer.waitForCallback(any())).thenAnswer(
        (_) async =>
            const CallbackResult(code: 'test-code', state: 'test-state'),
      );
      when(
        () => mockExchanger.exchange(
          code: any(named: 'code'),
          redirectUri: any(named: 'redirectUri'),
          clientId: any(named: 'clientId'),
          clientSecret: any(named: 'clientSecret'),
        ),
      ).thenAnswer((_) async => 'test-token');
      when(() => mockServer.stop()).thenAnswer((_) async {});

      await authService.startOAuthFlow(onStepChanged: (_) {});

      verify(
        () => mockExchanger.exchange(
          code: 'test-code',
          redirectUri: 'http://localhost:54321/callback',
          clientId: testClientId,
          clientSecret: testClientSecret,
        ),
      ).called(1);
    });
  });

  group('cancel', () {
    test('stops the server', () async {
      when(() => mockServer.stop()).thenAnswer((_) async {});

      authService.cancel();

      verify(() => mockServer.stop()).called(1);
    });
  });
}
