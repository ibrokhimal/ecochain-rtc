import 'dart:async';

import 'package:ecochain_meet_app/config/env.dart';
import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/auth/presentation/widgets/account_bar.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/meeting_results_page.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/widgets/rejoin_card.dart';
import 'package:ecochain_meet_app/features/meetings/presentation/widgets/create_meeting_dialog.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meet_app/shared/meeting_languages.dart';
import 'package:ecochain_meet_app/shared/widgets/language_menu.dart';
import 'package:ecochain_meet_app/shared/widgets/meeting_link_field.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Home: start a meeting or join one by link, or the meeting screen while a
/// call is active.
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
          appBar: AppBar(
            title: Text(context.t.meet.title),
            actions: [
              const AccountBar(showNewMeeting: false),
              if (hasResults) const _ResultsButton(),
              const LanguageMenu(),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: const _Start(),
                    ),
                  ),
                  if (showDevJoin)
                    SizedBox(
                      height: 760,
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
          ),
        );
      },
    );
  }
}

/// Headline, New meeting (or how to get it) and the link field.
class _Start extends ConsumerWidget {
  const _Start();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final c = MeetColors.of(context);
    final text = MeetText(c);
    final status = AuthService.isSupported ? ref.watch(authStatusProvider) : null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl * 2, bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(MeetIcons.camera, size: 44, color: c.accent),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.meet.headline,
            textAlign: TextAlign.center,
            style: text.title.copyWith(fontSize: 28, height: 1.2, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.meet.subtitle,
            textAlign: TextAlign.center,
            style: text.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xl),
          const RejoinCard(),
          switch (status) {
            SignedIn() => FilledButton.icon(
              key: const Key('home.newMeeting'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => CreateMeetingDialog.show(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(t.meetings.newMeeting),
            ),
            SignedOut() => _SignInHint(
              onSignIn: () => unawaited(AccountBar.signIn(context, ref.read(authServiceProvider))),
            ),
            SigningIn() || null => const SizedBox.shrink(),
          },
          const SizedBox(height: AppSpacing.xl),
          Text(t.meet.orJoin, style: text.caption.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: AppSpacing.sm),
          const MeetingLinkField(),
        ],
      ),
    );
  }
}

/// Why New meeting is missing and the way to it.
class _SignInHint extends StatelessWidget {
  const _SignInHint({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return Container(
      key: const Key('home.signInHint'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(MeetShapes.lg),
        border: Border.all(color: c.divider),
      ),
      child: Row(
        children: [
          Icon(Icons.badge_outlined, color: c.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(context.t.meet.signInHint)),
          const SizedBox(width: AppSpacing.sm),
          FilledButton.tonal(onPressed: onSignIn, child: Text(context.t.auth.signIn)),
        ],
      ),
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
