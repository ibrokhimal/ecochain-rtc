// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'current_route.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CurrentRoute)
final currentRouteProvider = CurrentRouteProvider._();

final class CurrentRouteProvider
    extends $NotifierProvider<CurrentRoute, RouteInfo?> {
  CurrentRouteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentRouteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentRouteHash();

  @$internal
  @override
  CurrentRoute create() => CurrentRoute();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RouteInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RouteInfo?>(value),
    );
  }
}

String _$currentRouteHash() => r'4a33e43f95596043499460e5ed57d72c5b765e7d';

abstract class _$CurrentRoute extends $Notifier<RouteInfo?> {
  RouteInfo? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RouteInfo?, RouteInfo?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RouteInfo?, RouteInfo?>,
              RouteInfo?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
