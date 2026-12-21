// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'join_prefs.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(JoinPrefs)
final joinPrefsProvider = JoinPrefsProvider._();

final class JoinPrefsProvider
    extends $NotifierProvider<JoinPrefs, JoinPrefsState> {
  JoinPrefsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'joinPrefsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$joinPrefsHash();

  @$internal
  @override
  JoinPrefs create() => JoinPrefs();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(JoinPrefsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<JoinPrefsState>(value),
    );
  }
}

String _$joinPrefsHash() => r'9e947c1344bea562831c1891edf03f5fd075d58d';

abstract class _$JoinPrefs extends $Notifier<JoinPrefsState> {
  JoinPrefsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<JoinPrefsState, JoinPrefsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<JoinPrefsState, JoinPrefsState>,
              JoinPrefsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
