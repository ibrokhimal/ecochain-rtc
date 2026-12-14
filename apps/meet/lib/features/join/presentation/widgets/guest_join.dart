import 'dart:async';

import 'package:ecochain_meet_app/shared/meeting_languages.dart';
import 'package:ecochain_meet_app/config/env.dart';
import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/presentation/join_link_controller.dart';
import 'package:ecochain_meet_app/features/join/presentation/join_messages.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_notice.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_scaffold.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Name and devices of a guest, or the meeting while the call is active.
class GuestJoin extends ConsumerStatefulWidget {
  const GuestJoin({super.key, required this.link});

  final MeetingLink link;

  @override
  ConsumerState<GuestJoin> createState() => _GuestJoinState();
}

class _GuestJoinState extends ConsumerState<GuestJoin> {
  /// When `rate_limited` comes without `Retry-After`.
  static const _defaultWait = Duration(seconds: 10);

  final _name = TextEditingController();
  bool _microphone = Env.microphone;
  bool _camera = Env.camera;
  bool _nameMissing = false;

  Timer? _countdown;
  int _secondsLeft = 0;

  @override
  void dispose() {
    _countdown?.cancel();
    _name.dispose();
    super.dispose();
  }

  void _startCountdown(Duration wait) {
    _countdown?.cancel();
    setState(() => _secondsLeft = (wait.inMilliseconds / 1000).ceil());
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  void _join() {
    final staff = ref.read(staffJoinProvider(widget.link.server)) != null;
    final name = _name.text.trim();
    setState(() => _nameMissing = !staff && name.isEmpty);
    if (_nameMissing) return;
    unawaited(
      ref
          .read(joinLinkControllerProvider(widget.link).notifier)
          .join(name: staff ? null : name, microphone: _microphone, camera: _camera),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = joinLinkControllerProvider(widget.link);
    ref.listen(provider, (_, next) {
      if (next.error case JoinFailure(code: JoinErrorCode.rateLimited, :final retryAfter)) {
        _startCountdown(retryAfter ?? _defaultWait);
      }
    });
    final state = ref.watch(provider);
    final staffName = ref.watch(staffJoinProvider(widget.link.server));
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
        final t = context.t;
        final busy = state.isLoading;
        final waiting = _secondsLeft > 0;
        final endReason = state.value == true ? session.disconnectReason : null;
        return JoinScaffold(
          children: [
            Text(t.join.subtitle(server: widget.link.server.authority), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            if (staffName != null)
              Text(
                key: const Key('join.asStaff'),
                staffName.isEmpty ? t.join.asStaffNoName : t.join.asStaff(name: staffName),
                textAlign: TextAlign.center,
              )
            else
              TextField(
                key: const Key('join.name'),
                controller: _name,
                enabled: !busy,
                maxLength: 64,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: t.join.name,
                  errorText: _nameMissing ? t.errors.required : null,
                  counterText: '',
                ),
                onSubmitted: waiting ? null : (_) => _join(),
              ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              title: Text(t.join.microphone),
              secondary: Icon(_microphone ? MeetIcons.mic : MeetIcons.micOff),
              value: _microphone,
              onChanged: busy ? null : (on) => setState(() => _microphone = on),
            ),
            SwitchListTile(
              title: Text(t.join.camera),
              secondary: Icon(_camera ? MeetIcons.camera : MeetIcons.cameraOff),
              value: _camera,
              onChanged: busy ? null : (on) => setState(() => _camera = on),
            ),
            const SizedBox(height: AppSpacing.md),
            if (state.error case final error?) ...[
              JoinNotice(joinErrorMessage(t, error), isError: true),
              const SizedBox(height: AppSpacing.md),
            ] else if (endReason != null) ...[
              JoinNotice(endReasonMessage(t, endReason)),
              const SizedBox(height: AppSpacing.md),
            ],
            FilledButton(
              key: const Key('join.submit'),
              onPressed: busy || waiting ? null : _join,
              child: busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(
                      waiting
                          ? t.join.retryIn(seconds: _secondsLeft)
                          : state.hasError
                          ? t.common.retry
                          : t.join.submit,
                    ),
            ),
          ],
        );
      },
    );
  }
}
