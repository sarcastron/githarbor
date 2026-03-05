import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class KeychainService {
  static const _tokenPrefix = 'token_';

  final FlutterSecureStorage _storage;

  KeychainService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  Future<String?> getToken(String userId) async {
    return _storage.read(key: '$_tokenPrefix$userId');
  }

  Future<void> saveToken(String userId, String token) async {
    await _storage.write(key: '$_tokenPrefix$userId', value: token);
  }

  Future<void> deleteToken(String userId) async {
    await _storage.delete(key: '$_tokenPrefix$userId');
  }

  Future<void> deleteAllTokens() async {
    await _storage.deleteAll();
  }

  Future<List<String>> getAllAccountIds() async {
    final allData = await _storage.readAll();
    return allData.keys
        .where((k) => k.startsWith(_tokenPrefix))
        .map((k) => k.substring(_tokenPrefix.length))
        .toList();
  }
}
