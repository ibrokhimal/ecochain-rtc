import 'package:ecochain_meet_app/config/env.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'meeting_service.g.dart';

/// Owns the one [RtcSession] of the app. It lives as long as the app, not a
/// page, so leaving or rebuilding a screen never ends the call.
class MeetingService {
  MeetingService({RtcSession? session}) : session = session ?? RtcSession();

  /// The call. A [ChangeNotifier]: listen to it for connection / meeting state.
  final RtcSession session;

  /// Link of the current or last call, shown in the call to share it; `null`
  /// for calls joined without a link (the developer form).
  Uri? get inviteLink => _inviteLink;
  Uri? _inviteLink;

  /// Connects to the room described by [request], joined with [inviteLink].
  Future<void> join(JoinRequest request, {Uri? inviteLink}) {
    _inviteLink = inviteLink;
    return session.connect(
      RtcConnectOptions(
        url: request.url,
        token: request.token,
        tokenProvider: request.tokenProvider,
        microphone: request.microphone,
        camera: request.camera,
        systemCall: MeetingStrings.systemCall('Ecochain Meet'),
        allowInsecureLocalhost: Env.allowInsecureLocalhost,
      ),
    );
  }

  void dispose() => session.dispose();
}

@Riverpod(keepAlive: true)
MeetingService meetingService(Ref ref) {
  final service = MeetingService();
  ref.onDispose(service.dispose);
  return service;
}
