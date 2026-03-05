import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harbor/services/keychain_service.dart';
import 'package:mocktail/mocktail.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockFlutterSecureStorage mockStorage;
  late KeychainService service;

  setUp(() {
    mockStorage = MockFlutterSecureStorage();
    service = KeychainService(storage: mockStorage);
  });

  group('getToken', () {
    test('returns stored token for userId', () async {
      when(
        () => mockStorage.read(key: 'token_123'),
      ).thenAnswer((_) async => 'abc123');

      final result = await service.getToken('123');

      expect(result, 'abc123');
      verify(() => mockStorage.read(key: 'token_123')).called(1);
    });

    test('returns null for missing userId', () async {
      when(
        () => mockStorage.read(key: 'token_missing'),
      ).thenAnswer((_) async => null);

      final result = await service.getToken('missing');

      expect(result, isNull);
    });
  });

  group('saveToken', () {
    test('writes token with correct key prefix', () async {
      when(
        () => mockStorage.write(key: 'token_456', value: 'secret'),
      ).thenAnswer((_) async {});

      await service.saveToken('456', 'secret');

      verify(
        () => mockStorage.write(key: 'token_456', value: 'secret'),
      ).called(1);
    });
  });

  group('deleteToken', () {
    test('deletes token with correct key', () async {
      when(() => mockStorage.delete(key: 'token_789')).thenAnswer((_) async {});

      await service.deleteToken('789');

      verify(() => mockStorage.delete(key: 'token_789')).called(1);
    });
  });

  group('deleteAllTokens', () {
    test('calls storage deleteAll', () async {
      when(() => mockStorage.deleteAll()).thenAnswer((_) async {});

      await service.deleteAllTokens();

      verify(() => mockStorage.deleteAll()).called(1);
    });
  });

  group('getAllAccountIds', () {
    test('returns account IDs with token prefix stripped', () async {
      when(() => mockStorage.readAll()).thenAnswer(
        (_) async => {
          'token_123': 'abc',
          'token_456': 'def',
          'other_key': 'value',
        },
      );

      final result = await service.getAllAccountIds();

      expect(result, containsAll(['123', '456']));
      expect(result, isNot(contains('other_key')));
    });

    test('returns empty list when no tokens stored', () async {
      when(() => mockStorage.readAll()).thenAnswer((_) async => {});

      final result = await service.getAllAccountIds();

      expect(result, isEmpty);
    });
  });
}
