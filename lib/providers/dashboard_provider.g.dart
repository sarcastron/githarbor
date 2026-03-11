// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$dashboardHash() => r'54502c44f847f2118d9fc18e9a470d07fe3d41b2';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

abstract class _$Dashboard
    extends BuildlessAutoDisposeAsyncNotifier<DashboardData> {
  late final Account account;
  late final DashboardContext context;

  FutureOr<DashboardData> build(Account account, DashboardContext context);
}

/// See also [Dashboard].
@ProviderFor(Dashboard)
const dashboardProvider = DashboardFamily();

/// See also [Dashboard].
class DashboardFamily extends Family<AsyncValue<DashboardData>> {
  /// See also [Dashboard].
  const DashboardFamily();

  /// See also [Dashboard].
  DashboardProvider call(Account account, DashboardContext context) {
    return DashboardProvider(account, context);
  }

  @override
  DashboardProvider getProviderOverride(covariant DashboardProvider provider) {
    return call(provider.account, provider.context);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'dashboardProvider';
}

/// See also [Dashboard].
class DashboardProvider
    extends AutoDisposeAsyncNotifierProviderImpl<Dashboard, DashboardData> {
  /// See also [Dashboard].
  DashboardProvider(Account account, DashboardContext context)
    : this._internal(
        () => Dashboard()
          ..account = account
          ..context = context,
        from: dashboardProvider,
        name: r'dashboardProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$dashboardHash,
        dependencies: DashboardFamily._dependencies,
        allTransitiveDependencies: DashboardFamily._allTransitiveDependencies,
        account: account,
        context: context,
      );

  DashboardProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.account,
    required this.context,
  }) : super.internal();

  final Account account;
  final DashboardContext context;

  @override
  FutureOr<DashboardData> runNotifierBuild(covariant Dashboard notifier) {
    return notifier.build(account, context);
  }

  @override
  Override overrideWith(Dashboard Function() create) {
    return ProviderOverride(
      origin: this,
      override: DashboardProvider._internal(
        () => create()
          ..account = account
          ..context = context,
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        account: account,
        context: context,
      ),
    );
  }

  @override
  AutoDisposeAsyncNotifierProviderElement<Dashboard, DashboardData>
  createElement() {
    return _DashboardProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is DashboardProvider &&
        other.account == account &&
        other.context == context;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, account.hashCode);
    hash = _SystemHash.combine(hash, context.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin DashboardRef on AutoDisposeAsyncNotifierProviderRef<DashboardData> {
  /// The parameter `account` of this provider.
  Account get account;

  /// The parameter `context` of this provider.
  DashboardContext get context;
}

class _DashboardProviderElement
    extends AutoDisposeAsyncNotifierProviderElement<Dashboard, DashboardData>
    with DashboardRef {
  _DashboardProviderElement(super.provider);

  @override
  Account get account => (origin as DashboardProvider).account;
  @override
  DashboardContext get context => (origin as DashboardProvider).context;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
