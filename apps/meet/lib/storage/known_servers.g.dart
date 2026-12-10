// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'known_servers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(KnownServers)
final knownServersProvider = KnownServersProvider._();

final class KnownServersProvider
    extends $NotifierProvider<KnownServers, KnownServersState> {
  KnownServersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knownServersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knownServersHash();

  @$internal
  @override
  KnownServers create() => KnownServers();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KnownServersState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KnownServersState>(value),
    );
  }
}

String _$knownServersHash() => r'74e6511d5ae4c3f7fea8cd3505d8f94035688a0d';

abstract class _$KnownServers extends $Notifier<KnownServersState> {
  KnownServersState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<KnownServersState, KnownServersState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<KnownServersState, KnownServersState>,
              KnownServersState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
