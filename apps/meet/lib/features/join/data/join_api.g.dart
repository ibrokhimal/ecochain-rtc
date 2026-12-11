// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'join_api.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Transport of [JoinApi]; tests replace it.

@ProviderFor(joinHttpAdapter)
final joinHttpAdapterProvider = JoinHttpAdapterProvider._();

/// Transport of [JoinApi]; tests replace it.

final class JoinHttpAdapterProvider
    extends
        $FunctionalProvider<
          HttpClientAdapter,
          HttpClientAdapter,
          HttpClientAdapter
        >
    with $Provider<HttpClientAdapter> {
  /// Transport of [JoinApi]; tests replace it.
  JoinHttpAdapterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'joinHttpAdapterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$joinHttpAdapterHash();

  @$internal
  @override
  $ProviderElement<HttpClientAdapter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HttpClientAdapter create(Ref ref) {
    return joinHttpAdapter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HttpClientAdapter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HttpClientAdapter>(value),
    );
  }
}

String _$joinHttpAdapterHash() => r'f1ba42e345823759e49427c8c353755f29230c55';

/// One client per server. It is not closed with the provider: a running call
/// keeps it to refresh its token after the join page is gone.
///
/// Only the home server gets the staff login's token: another server named by
/// a link is reached as a guest.

@ProviderFor(joinApi)
final joinApiProvider = JoinApiFamily._();

/// One client per server. It is not closed with the provider: a running call
/// keeps it to refresh its token after the join page is gone.
///
/// Only the home server gets the staff login's token: another server named by
/// a link is reached as a guest.

final class JoinApiProvider
    extends $FunctionalProvider<JoinApi, JoinApi, JoinApi>
    with $Provider<JoinApi> {
  /// One client per server. It is not closed with the provider: a running call
  /// keeps it to refresh its token after the join page is gone.
  ///
  /// Only the home server gets the staff login's token: another server named by
  /// a link is reached as a guest.
  JoinApiProvider._({
    required JoinApiFamily super.from,
    required MeetServer super.argument,
  }) : super(
         retry: null,
         name: r'joinApiProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$joinApiHash();

  @override
  String toString() {
    return r'joinApiProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<JoinApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  JoinApi create(Ref ref) {
    final argument = this.argument as MeetServer;
    return joinApi(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(JoinApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<JoinApi>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is JoinApiProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$joinApiHash() => r'27fd52625122bd925ee028aebf760aa9cc8db155';

/// One client per server. It is not closed with the provider: a running call
/// keeps it to refresh its token after the join page is gone.
///
/// Only the home server gets the staff login's token: another server named by
/// a link is reached as a guest.

final class JoinApiFamily extends $Family
    with $FunctionalFamilyOverride<JoinApi, MeetServer> {
  JoinApiFamily._()
    : super(
        retry: null,
        name: r'joinApiProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One client per server. It is not closed with the provider: a running call
  /// keeps it to refresh its token after the join page is gone.
  ///
  /// Only the home server gets the staff login's token: another server named by
  /// a link is reached as a guest.

  JoinApiProvider call(MeetServer server) =>
      JoinApiProvider._(argument: server, from: this);

  @override
  String toString() => r'joinApiProvider';
}
