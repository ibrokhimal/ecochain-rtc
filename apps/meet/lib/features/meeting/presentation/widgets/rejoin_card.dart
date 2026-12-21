import 'dart:async';

import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meet_app/storage/last_meeting.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Why the last meeting is offered again.
enum RejoinReason {
  /// The user left it themselves.
  left,

  /// The connection broke or was refused.
  lost,

  /// The app was closed during the call: nothing is known about how it ended.
  closed,
}

/// The last meeting is offered this long after joining it.
const rejoinWindow = Duration(hours: 12);

/// Why [last] may be joined again, or `null` when it should not be offered:
/// there is none, a call is on, it is too old, or it ended for everybody.
RejoinReason? rejoinReason(LastMeetingState last, RtcSession session, {required DateTime now}) {
  final joinedAt = last.joinedAt;
  if (last.link == null || joinedAt == null) return null;
  if (session.isActive || now.difference(joinedAt) > rejoinWindow) return null;
  return switch (session.disconnectReason) {
    null => RejoinReason.closed,
    RtcDisconnectReason.left => RejoinReason.left,
    // Over, or this user may not come back.
    RtcDisconnectReason.roomEnded || RtcDisconnectReason.removed || RtcDisconnectReason.roomNotFound => null,
    _ => RejoinReason.lost,
  };
}

/// "Return to the meeting" on the home page after leaving or losing a call.
class RejoinCard extends ConsumerWidget {
  const RejoinCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastMeetingProvider);
    final session = ref.watch(meetingServiceProvider).session;
    return ListenableBuilder(listenable: session, builder: (context, _) => _card(context, ref, last, session));
  }

  Widget _card(BuildContext context, WidgetRef ref, LastMeetingState last, RtcSession session) {
    final reason = rejoinReason(last, session, now: DateTime.now());
    final link = last.link == null ? null : MeetingLink.tryParse(last.link!);
    if (reason == null || link == null) return const SizedBox.shrink();
    final t = context.t;
    final c = MeetColors.of(context);
    final text = MeetText(c);
    return Container(
      key: const Key('home.rejoin'),
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(MeetShapes.lg),
        border: Border.all(color: c.accent.withValues(alpha: .25)),
      ),
      child: Row(
        children: [
          Icon(Icons.history_rounded, color: c.accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last.title.isEmpty ? t.meet.rejoin.title : last.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(switch (reason) {
                  RejoinReason.left => t.meet.rejoin.left,
                  RejoinReason.lost => t.meet.rejoin.lost,
                  RejoinReason.closed => t.meet.rejoin.closed,
                }, style: text.caption.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton(
            key: const Key('home.rejoin.go'),
            onPressed: () => context.go(link.location(home: ref.read(homeServerProvider))),
            child: Text(t.meet.rejoin.go),
          ),
          IconButton(
            key: const Key('home.rejoin.hide'),
            tooltip: t.meet.rejoin.hide,
            onPressed: () => unawaited(ref.read(lastMeetingProvider.notifier).clear()),
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
