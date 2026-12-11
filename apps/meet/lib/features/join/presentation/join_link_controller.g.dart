// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'join_link_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Joins the meeting of one link: as staff when signed in for its server
/// (no [name] then), otherwise as a guest.
///
/// The value is `true` once a call was started from this page. Errors are
/// [JoinFailure] (backend) or [RtcException] (RTC server).

@ProviderFor(JoinLinkController)
final joinLinkControllerProvider = JoinLinkControllerFamily._();

/// Joins the meeting of one link: as staff when signed in for its server
/// (no [name] then), otherwise as a guest.
///
/// The value is `true` once a call was started from this page. Errors are
/// [JoinFailure] (backend) or [RtcException] (RTC server).
final class JoinLinkControllerProvider
    extends $NotifierProvider<JoinLinkController, AsyncValue<bool>> {
  /// Joins the meeting of one link: as staff when signed in for its server
  /// (no [name] then), otherwise as a guest.
  ///
  /// The value is `true` once a call was started from this page. Errors are
  /// [JoinFailure] (backend) or [RtcException] (RTC server).
  JoinLinkControllerProvider._({
    required JoinLinkControllerFamily super.from,
    required MeetingLink super.argument,
  }) : super(
         retry: null,
         name: r'joinLinkControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$joinLinkControllerHash();

  @override
  String toString() {
    return r'joinLinkControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  JoinLinkController create() => JoinLinkController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<bool> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<bool>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is JoinLinkControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$joinLinkControllerHash() =>
    r'1f663208d23a3552ed5e7620dace0396682b4bc7';

/// Joins the meeting of one link: as staff when signed in for its server
/// (no [name] then), otherwise as a guest.
///
/// The value is `true` once a call was started from this page. Errors are
/// [JoinFailure] (backend) or [RtcException] (RTC server).

final class JoinLinkControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          JoinLinkController,
          AsyncValue<bool>,
          AsyncValue<bool>,
          AsyncValue<bool>,
          MeetingLink
        > {
  JoinLinkControllerFamily._()
    : super(
        retry: null,
        name: r'joinLinkControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Joins the meeting of one link: as staff when signed in for its server
  /// (no [name] then), otherwise as a guest.
  ///
  /// The value is `true` once a call was started from this page. Errors are
  /// [JoinFailure] (backend) or [RtcException] (RTC server).

  JoinLinkControllerProvider call(MeetingLink link) =>
      JoinLinkControllerProvider._(argument: link, from: this);

  @override
  String toString() => r'joinLinkControllerProvider';
}

/// Joins the meeting of one link: as staff when signed in for its server
/// (no [name] then), otherwise as a guest.
///
/// The value is `true` once a call was started from this page. Errors are
/// [JoinFailure] (backend) or [RtcException] (RTC server).

abstract class _$JoinLinkController extends $Notifier<AsyncValue<bool>> {
  late final _$args = ref.$arg as MeetingLink;
  MeetingLink get link => _$args;

  AsyncValue<bool> build(MeetingLink link);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, AsyncValue<bool>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, AsyncValue<bool>>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
