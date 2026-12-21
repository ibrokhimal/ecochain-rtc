import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_response.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meet_app/storage/last_meeting.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';


part 'join_link_controller.g.dart';

/// Joins the meeting of one link: as staff when signed in for its server
/// (no [name] then), otherwise as a guest.
///
/// The value is `true` once a call was started from this page. Errors are
/// [JoinFailure] (backend) or [RtcException] (RTC server).
@riverpod
class JoinLinkController extends _$JoinLinkController {
  /// Waits before repeating a join answered with `rtc_unavailable`.
  static const _backoff = [Duration(seconds: 1), Duration(seconds: 2), Duration(seconds: 4)];

  @override
  AsyncValue<bool> build(MeetingLink link) => const AsyncData(false);

  /// [microphoneId], [cameraId] and [speakerId] pick devices
  /// (`RtcMediaDevice.id`); `null` keeps the platform default.
  Future<void> join({
    String? name,
    required bool microphone,
    required bool camera,
    String? microphoneId,
    String? cameraId,
    String? speakerId,
  }) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final api = ref.read(joinApiProvider(link.server));
    final meeting = ref.read(meetingServiceProvider);
    // Read now: the page may be closed by the time the call starts.
    final last = ref.read(lastMeetingProvider.notifier);
    try {
      final joined = await _requestAccess(api, name);
      if (joined == null || !ref.mounted) return;
      await RtcSession.requestPermissions(microphone: microphone, camera: camera);
      if (!ref.mounted) return; // the user left the page: do not start a call
      // Remembered by the session and applied when it opens the devices.
      if (microphoneId != null) await meeting.session.selectMicrophone(microphoneId);
      if (cameraId != null) await meeting.session.selectCamera(cameraId);
      if (speakerId != null) await meeting.session.selectSpeaker(speakerId);
      await meeting.join(
        JoinRequest(
          url: joined.rtc.url,
          token: joined.rtc.token,
          tokenProvider: () => _refreshToken(api, joined.rejoinKey),
          microphone: microphone,
          camera: camera,
        ),
        inviteLink: link.uri,
      );
      last
        ..setLink(link.uri.toString())
        ..setTitle(joined.meeting.title)
        ..setJoinedAt(DateTime.now());
      if (ref.mounted) state = const AsyncData(true);
    } on JoinFailure catch (e, st) {
      // The meeting cannot be joined again by this link: stop offering it.
      final gone = switch (e.code) {
        JoinErrorCode.meetingEnded || JoinErrorCode.linkExpired || JoinErrorCode.linkNotFound => true,
        _ => false,
      };
      if (gone && last.state.link == link.uri.toString()) await last.clear();
      if (ref.mounted) state = AsyncError(e, st);
    } on RtcException catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
    }
  }

  /// `null` when the page was closed while waiting.
  Future<JoinResponse?> _requestAccess(JoinApi api, String? name) async {
    for (final wait in _backoff) {
      try {
        return await api.join(code: link.code, name: name);
      } on JoinFailure catch (e) {
        if (e.code != JoinErrorCode.rtcUnavailable) rethrow;
      }
      await Future<void>.delayed(wait);
      if (!ref.mounted) return null;
    }
    return api.join(code: link.code, name: name);
  }
}

/// `tokenProvider` of a call joined by link. Final refusals become fatal
/// [RtcException]s, which end the call; the SDK retries everything else.
Future<String> _refreshToken(JoinApi api, String rejoinKey) async {
  try {
    return await api.refreshToken(rejoinKey);
  } on JoinFailure catch (e) {
    final fatal = switch (e.code) {
      JoinErrorCode.meetingEnded => RtcErrorCode.roomEnded,
      JoinErrorCode.forbidden || JoinErrorCode.loginRequired => RtcErrorCode.forbidden,
      JoinErrorCode.linkNotFound || JoinErrorCode.linkExpired => RtcErrorCode.unauthorized,
      _ => null,
    };
    if (fatal == null) rethrow;
    throw RtcException(fatal, 'token refresh refused: ${e.code.name}');
  }
}
