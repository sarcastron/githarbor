import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:harbor/services/database_service.dart';
import 'package:harbor/services/keychain_service.dart';
import 'package:harbor/models/account.dart';

part 'accounts_provider.g.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

final keychainServiceProvider = Provider<KeychainService>((ref) {
  return KeychainService();
});

@riverpod
class Accounts extends _$Accounts {
  late DatabaseService _database;
  late KeychainService _keychain;

  @override
  Future<List<Account>> build() async {
    _database = ref.read(databaseServiceProvider);
    _keychain = ref.read(keychainServiceProvider);
    return _database.getAllAccounts();
  }

  Future<void> addAccount(Account account, String accessToken) async {
    await _database.saveAccount(account);
    await _keychain.saveToken(account.id, accessToken);
    state = AsyncData([...state.value ?? [], account]);
  }

  Future<void> removeAccount(String accountId) async {
    await _database.deleteAccount(accountId);
    await _keychain.deleteToken(accountId);
    state = AsyncData(
      (state.value ?? []).where((a) => a.id != accountId).toList(),
    );
  }

  Future<String?> getToken(String accountId) async {
    return _keychain.getToken(accountId);
  }
}
