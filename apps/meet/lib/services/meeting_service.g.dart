// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'meeting_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(meetingService)
final meetingServiceProvider = MeetingServiceProvider._();

final class MeetingServiceProvider extends $FunctionalProvider<MeetingService, MeetingService, MeetingService>
    with $Provider<MeetingService> {
  MeetingServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meetingServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meetingServiceHash();

  @$internal
  @override
  $ProviderElement<MeetingService> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  MeetingService create(Ref ref) {
    return meetingService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MeetingService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MeetingService>(value),
    );
  }
}

String _$meetingServiceHash() => r'b495dded14698ce355dfa0f22119b78ecdea92d3';
