import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor/services/token_exchanger.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late MockDio mockDio;
  late GitHubTokenExchanger exchanger;

  setUp(() {
    mockDio = MockDio();
    exchanger = GitHubTokenExchanger(dio: mockDio);
  });

  group('exchange', () {
    test('returns access token on success', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {'access_token': 'gho_test_token'},
          statusCode: 200,
          requestOptions: RequestOptions(path: ''),
        ),
      );

      final token = await exchanger.exchange(
        code: 'test-code',
        redirectUri: 'http://localhost:54321/callback',
        clientId: 'test-client-id',
        clientSecret: 'test-client-secret',
      );

      expect(token, 'gho_test_token');
    });

    test('throws on GitHub error response', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {
            'error': 'bad_verification_code',
            'error_description': 'The code passed is incorrect or expired.',
          },
          statusCode: 200,
          requestOptions: RequestOptions(path: ''),
        ),
      );

      expect(
        () => exchanger.exchange(
          code: 'bad-code',
          redirectUri: 'http://localhost:54321/callback',
          clientId: 'test-client-id',
          clientSecret: 'test-client-secret',
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('incorrect or expired'),
          ),
        ),
      );
    });

    test('throws on missing access_token', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {},
          statusCode: 200,
          requestOptions: RequestOptions(path: ''),
        ),
      );

      expect(
        () => exchanger.exchange(
          code: 'test-code',
          redirectUri: 'http://localhost:54321/callback',
          clientId: 'test-client-id',
          clientSecret: 'test-client-secret',
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('No access token'),
          ),
        ),
      );
    });

    test('throws on null response', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: null,
          statusCode: 200,
          requestOptions: RequestOptions(path: ''),
        ),
      );

      expect(
        () => exchanger.exchange(
          code: 'test-code',
          redirectUri: 'http://localhost:54321/callback',
          clientId: 'test-client-id',
          clientSecret: 'test-client-secret',
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('No response from GitHub'),
          ),
        ),
      );
    });

    test('sends correct request body', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {'access_token': 'gho_test_token'},
          statusCode: 200,
          requestOptions: RequestOptions(path: ''),
        ),
      );

      await exchanger.exchange(
        code: 'test-code',
        redirectUri: 'http://localhost:54321/callback',
        clientId: 'test-client-id',
        clientSecret: 'test-client-secret',
      );

      final captured =
          verify(
                () => mockDio.post<Map<String, dynamic>>(
                  any(),
                  data: captureAny(named: 'data'),
                  options: any(named: 'options'),
                ),
              ).captured.single
              as Map<String, dynamic>;

      expect(captured['client_id'], 'test-client-id');
      expect(captured['client_secret'], 'test-client-secret');
      expect(captured['code'], 'test-code');
      expect(captured['redirect_uri'], 'http://localhost:54321/callback');
    });

    test('sends correct Accept header', () async {
      when(
        () => mockDio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: {'access_token': 'gho_test_token'},
          statusCode: 200,
          requestOptions: RequestOptions(path: ''),
        ),
      );

      await exchanger.exchange(
        code: 'test-code',
        redirectUri: 'http://localhost:54321/callback',
        clientId: 'test-client-id',
        clientSecret: 'test-client-secret',
      );

      final captured =
          verify(
                () => mockDio.post<Map<String, dynamic>>(
                  any(),
                  data: any(named: 'data'),
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;

      expect(captured.headers?['Accept'], 'application/json');
    });
  });
}
