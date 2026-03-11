import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:harbor/models/dashboard_context.dart';

part 'active_context_provider.g.dart';

@riverpod
class ActiveContext extends _$ActiveContext {
  @override
  DashboardContext build() {
    return const PersonalContext();
  }

  void set(DashboardContext context) {
    state = context;
  }
}
