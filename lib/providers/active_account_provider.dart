import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:harbor/models/account.dart';

part 'active_account_provider.g.dart';

@riverpod
class ActiveAccount extends _$ActiveAccount {
  @override
  Account? build() {
    return null;
  }

  void set(Account account) {
    state = account;
  }

  void clear() {
    state = null;
  }
}
