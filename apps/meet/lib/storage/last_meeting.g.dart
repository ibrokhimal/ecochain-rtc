// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'last_meeting.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LastMeeting)
final lastMeetingProvider = LastMeetingProvider._();

final class LastMeetingProvider
    extends $NotifierProvider<LastMeeting, LastMeetingState> {
  LastMeetingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastMeetingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastMeetingHash();

  @$internal
  @override
  LastMeeting create() => LastMeeting();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LastMeetingState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LastMeetingState>(value),
    );
  }
}

String _$lastMeetingHash() => r'eb8ad504f7bd7584a771bdb481b6666f310d7255';

abstract class _$LastMeeting extends $Notifier<LastMeetingState> {
  LastMeetingState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LastMeetingState, LastMeetingState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LastMeetingState, LastMeetingState>,
              LastMeetingState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
