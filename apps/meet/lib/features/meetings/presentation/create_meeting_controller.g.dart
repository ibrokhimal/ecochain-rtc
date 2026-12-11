// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_meeting_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Creates a meeting on the home server as the signed-in staff member.
///
/// The value is the new meeting once created. Errors are [JoinFailure].

@ProviderFor(CreateMeetingController)
final createMeetingControllerProvider = CreateMeetingControllerProvider._();

/// Creates a meeting on the home server as the signed-in staff member.
///
/// The value is the new meeting once created. Errors are [JoinFailure].
final class CreateMeetingControllerProvider
    extends
        $NotifierProvider<
          CreateMeetingController,
          AsyncValue<CreatedMeeting?>
        > {
  /// Creates a meeting on the home server as the signed-in staff member.
  ///
  /// The value is the new meeting once created. Errors are [JoinFailure].
  CreateMeetingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'createMeetingControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$createMeetingControllerHash();

  @$internal
  @override
  CreateMeetingController create() => CreateMeetingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<CreatedMeeting?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<CreatedMeeting?>>(value),
    );
  }
}

String _$createMeetingControllerHash() =>
    r'd3c2621628b2f1f01892978814024dc3aadb64d9';

/// Creates a meeting on the home server as the signed-in staff member.
///
/// The value is the new meeting once created. Errors are [JoinFailure].

abstract class _$CreateMeetingController
    extends $Notifier<AsyncValue<CreatedMeeting?>> {
  AsyncValue<CreatedMeeting?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<CreatedMeeting?>, AsyncValue<CreatedMeeting?>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<CreatedMeeting?>,
                AsyncValue<CreatedMeeting?>
              >,
              AsyncValue<CreatedMeeting?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
