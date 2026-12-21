import 'package:ecochain_meet_app/features/meeting/presentation/widgets/rejoin_card.dart';
import 'package:ecochain_meet_app/storage/last_meeting.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Session extends RtcSession {
  _Session({this.active = false, this.reason});

  final bool active;
  final RtcDisconnectReason? reason;

  @override
  bool get isActive => active;

  @override
  RtcDisconnectReason? get disconnectReason => reason;
}

void main() {
  final now = DateTime(2026, 12, 21, 12);
  LastMeetingState last({
    String? link = 'https://meet.ecochain.uz/j/k7Qm2xV9pR4tLw8sZn3bYc',
    Duration ago = Duration.zero,
  }) => LastMeetingState(link: link, title: 'Yig‘ilish', joinedAt: now.subtract(ago));

  test('leaving or losing the call offers it again', () {
    expect(rejoinReason(last(), _Session(reason: RtcDisconnectReason.left), now: now), RejoinReason.left);
    expect(rejoinReason(last(), _Session(reason: RtcDisconnectReason.networkFailed), now: now), RejoinReason.lost);
    expect(rejoinReason(last(), _Session(reason: RtcDisconnectReason.error), now: now), RejoinReason.lost);
  });

  test('after a restart nothing is known, so it is offered as closed', () {
    expect(rejoinReason(last(), _Session(), now: now), RejoinReason.closed);
  });

  test('a meeting that is over or that removed the user is not offered', () {
    for (final reason in [
      RtcDisconnectReason.roomEnded,
      RtcDisconnectReason.removed,
      RtcDisconnectReason.roomNotFound,
    ]) {
      expect(
        rejoinReason(last(), _Session(reason: reason), now: now),
        isNull,
        reason: reason.name,
      );
    }
  });

  test('nothing is offered during a call, without a link or after the window', () {
    expect(rejoinReason(last(), _Session(active: true), now: now), isNull);
    expect(rejoinReason(last(link: null), _Session(), now: now), isNull);
    expect(rejoinReason(last(ago: rejoinWindow + const Duration(minutes: 1)), _Session(), now: now), isNull);
  });
}
