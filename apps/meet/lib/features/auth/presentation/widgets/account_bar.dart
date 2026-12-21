import 'dart:async';

import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/meetings/presentation/widgets/create_meeting_dialog.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Staff login in the app bar: Sign in, or the name with Sign out and
/// New meeting. Desktop only; elsewhere it shows nothing.
class AccountBar extends ConsumerWidget {
  const AccountBar({super.key, this.showNewMeeting = true});

  /// Shows New meeting next to the name; off where the page has its own.
  final bool showNewMeeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!AuthService.isSupported) return const SizedBox.shrink();
    ref.listen(authStatusProvider, (previous, next) {
      if (next case SignedOut(expired: true) when previous is! SignedOut) {
        _tell(context, context.t.auth.sessionExpired);
      }
    });
    final auth = ref.read(authServiceProvider);
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: switch (ref.watch(authStatusProvider)) {
        SignedOut() => TextButton.icon(
          key: const Key('account.signIn'),
          onPressed: () => unawaited(signIn(context, auth)),
          icon: const Icon(Icons.login_rounded, size: 18),
          label: Text(t.auth.signIn),
        ),
        SigningIn(:final restoring) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: restoring ? '' : t.auth.waiting,
              child: const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            if (!restoring) ...[
              Gaps.xs,
              TextButton(key: const Key('account.cancel'), onPressed: auth.cancelSignIn, child: Text(t.auth.cancel)),
            ],
          ],
        ),
        SignedIn(:final displayName) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<void>(
              key: const Key('account.menu'),
              tooltip: '',
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const Key('account.signOut'),
                  onTap: () => unawaited(auth.signOut()),
                  child: Text(t.auth.signOut),
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.account_circle_outlined, size: 20),
                    Gaps.xs,
                    Text(displayName == null || displayName.isEmpty ? t.auth.staff : displayName),
                    const Icon(Icons.arrow_drop_down_rounded),
                  ],
                ),
              ),
            ),
            if (showNewMeeting) ...[
              Gaps.sm,
              FilledButton.icon(
                key: const Key('account.newMeeting'),
                onPressed: () => CreateMeetingDialog.show(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(t.meetings.newMeeting),
              ),
            ],
          ],
        ),
      },
    );
  }

  /// Opens the login page; failures become a snack bar.
  static Future<void> signIn(BuildContext context, AuthService auth) async {
    try {
      await auth.signIn();
    } on AuthFailure catch (e) {
      if (!context.mounted) return;
      final t = context.t;
      _tell(context, switch (e.code) {
        AuthErrorCode.unavailable => t.auth.errors.unavailable,
        AuthErrorCode.timedOut => t.auth.errors.timedOut,
        _ => t.auth.errors.failed,
      });
    }
  }

  static void _tell(BuildContext context, String message) =>
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
}
