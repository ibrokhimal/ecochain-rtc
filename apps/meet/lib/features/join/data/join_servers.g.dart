// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'join_servers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Server of a `/j/:code` route that names no other: on the web the one the
/// page was loaded from, in native apps the default SaaS address.

@ProviderFor(homeServer)
final homeServerProvider = HomeServerProvider._();

/// Server of a `/j/:code` route that names no other: on the web the one the
/// page was loaded from, in native apps the default SaaS address.

final class HomeServerProvider
    extends $FunctionalProvider<MeetServer?, MeetServer?, MeetServer?>
    with $Provider<MeetServer?> {
  /// Server of a `/j/:code` route that names no other: on the web the one the
  /// page was loaded from, in native apps the default SaaS address.
  HomeServerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeServerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeServerHash();

  @$internal
  @override
  $ProviderElement<MeetServer?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MeetServer? create(Ref ref) {
    return homeServer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MeetServer? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MeetServer?>(value),
    );
  }
}

String _$homeServerHash() => r'225e39b9c9d44fa0bcb3b04f701ade69aa69b9ca';

/// Whether requests may be sent to [server] without asking the user.

@ProviderFor(isKnownServer)
final isKnownServerProvider = IsKnownServerFamily._();

/// Whether requests may be sent to [server] without asking the user.

final class IsKnownServerProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether requests may be sent to [server] without asking the user.
  IsKnownServerProvider._({
    required IsKnownServerFamily super.from,
    required MeetServer super.argument,
  }) : super(
         retry: null,
         name: r'isKnownServerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$isKnownServerHash();

  @override
  String toString() {
    return r'isKnownServerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as MeetServer;
    return isKnownServer(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is IsKnownServerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$isKnownServerHash() => r'ac7856db3c4bdfd12d3cd9de7e4a40ba2014da72';

/// Whether requests may be sent to [server] without asking the user.

final class IsKnownServerFamily extends $Family
    with $FunctionalFamilyOverride<bool, MeetServer> {
  IsKnownServerFamily._()
    : super(
        retry: null,
        name: r'isKnownServerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether requests may be sent to [server] without asking the user.

  IsKnownServerProvider call(MeetServer server) =>
      IsKnownServerProvider._(argument: server, from: this);

  @override
  String toString() => r'isKnownServerProvider';
}

/// The name a signed-in staff member joins [server] with, or `null` when they
/// join it as a guest (signed out, or not the home server). Empty when the
/// login system sent no name.

@ProviderFor(staffJoin)
final staffJoinProvider = StaffJoinFamily._();

/// The name a signed-in staff member joins [server] with, or `null` when they
/// join it as a guest (signed out, or not the home server). Empty when the
/// login system sent no name.

final class StaffJoinProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// The name a signed-in staff member joins [server] with, or `null` when they
  /// join it as a guest (signed out, or not the home server). Empty when the
  /// login system sent no name.
  StaffJoinProvider._({
    required StaffJoinFamily super.from,
    required MeetServer super.argument,
  }) : super(
         retry: null,
         name: r'staffJoinProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$staffJoinHash();

  @override
  String toString() {
    return r'staffJoinProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    final argument = this.argument as MeetServer;
    return staffJoin(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StaffJoinProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$staffJoinHash() => r'bcd89bba0cfa5ed599deda95bfb2a21d99b46768';

/// The name a signed-in staff member joins [server] with, or `null` when they
/// join it as a guest (signed out, or not the home server). Empty when the
/// login system sent no name.

final class StaffJoinFamily extends $Family
    with $FunctionalFamilyOverride<String?, MeetServer> {
  StaffJoinFamily._()
    : super(
        retry: null,
        name: r'staffJoinProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The name a signed-in staff member joins [server] with, or `null` when they
  /// join it as a guest (signed out, or not the home server). Empty when the
  /// login system sent no name.

  StaffJoinProvider call(MeetServer server) =>
      StaffJoinProvider._(argument: server, from: this);

  @override
  String toString() => r'staffJoinProvider';
}
