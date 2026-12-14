import 'package:ecochain_meet_app/shared/meeting_languages.dart';
import 'package:ecochain_meet_app/config/env.dart';
import 'package:ecochain_meet_app/features/auth/presentation/widgets/account_bar.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/meeting_results_page.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meet_app/shared/widgets/meeting_link_field.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Home: a field for a meeting link and the join form, or the meeting screen while a call is active.
class MeetPage extends ConsumerWidget {
  const MeetPage({super.key, this.showDevJoin = Env.showDevJoin});

  static const path = '/';
  static const name = 'meet';

  /// Shows [JoinPanel] under the link field; development builds only.
  final bool showDevJoin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meeting = ref.watch(meetingServiceProvider);
    final session = meeting.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        if (session.isActive) {
          return MeetingView(
            session: session,
            inviteLink: meeting.inviteLink,
            languages: meetingLanguages(context, ref),
          );
        }
        final hasResults = session.meetingState.instanceId != null;
        return Scaffold(
          appBar: hasResults || AuthService.isSupported
              ? AppBar(
                  title: Text(context.t.meet.title),
                  actions: [const AccountBar(), if (hasResults) const _ResultsButton()],
                )
              : null,
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  constraints: const BoxConstraints(maxWidth: 492), // as wide as the card of JoinPanel
                  child: const MeetingLinkField(),
                ),
                if (showDevJoin)
                  Expanded(
                    child: JoinPanel(
                      onJoin: meeting.join,
                      initialUrl: Env.rtcUrl,
                      room: Env.room,
                      identity: Env.identity,
                      displayName: Env.displayName.isEmpty ? context.t.meet.defaultName : Env.displayName,
                      lastEndReason: session.disconnectReason,
                      initialMicrophone: Env.microphone,
                      initialCamera: Env.camera,
                      autoJoin: Env.autoJoin,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ResultsButton extends StatelessWidget {
  const _ResultsButton();

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => context.pushNamed(MeetingResultsPage.name),
    icon: const Icon(Icons.assignment_outlined),
    label: Text(context.t.meet.results),
  );
}
