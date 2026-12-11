// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'oidc_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The staff login of this build (`OIDC_ISSUER`, `OIDC_CLIENT_ID`).

@ProviderFor(oidcClient)
final oidcClientProvider = OidcClientProvider._();

/// The staff login of this build (`OIDC_ISSUER`, `OIDC_CLIENT_ID`).

final class OidcClientProvider
    extends $FunctionalProvider<OidcClient, OidcClient, OidcClient>
    with $Provider<OidcClient> {
  /// The staff login of this build (`OIDC_ISSUER`, `OIDC_CLIENT_ID`).
  OidcClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'oidcClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$oidcClientHash();

  @$internal
  @override
  $ProviderElement<OidcClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OidcClient create(Ref ref) {
    return oidcClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OidcClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OidcClient>(value),
    );
  }
}

String _$oidcClientHash() => r'6f7df7500845a34e2fccb932a9a8f34013e87288';
