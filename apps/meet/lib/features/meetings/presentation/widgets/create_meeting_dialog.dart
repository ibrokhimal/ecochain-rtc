import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/created_meeting.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/presentation/join_messages.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_notice.dart';
import 'package:ecochain_meet_app/features/meetings/presentation/create_meeting_controller.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Name and options of a new meeting, then its link to copy or join.
class CreateMeetingDialog extends ConsumerStatefulWidget {
  const CreateMeetingDialog({super.key});

  static Future<void> show(BuildContext context) =>
      showDialog<void>(context: context, builder: (_) => const CreateMeetingDialog());

  @override
  ConsumerState<CreateMeetingDialog> createState() => _CreateMeetingDialogState();
}

class _CreateMeetingDialogState extends ConsumerState<CreateMeetingDialog> {
  static const _maxTitle = 200;

  final _title = TextEditingController();
  bool _guestsAllowed = true;
  bool _lobby = false;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String get _name => _title.text.trim();

  bool get _tooLong => _name.characters.length > _maxTitle;

  void _create() => ref
      .read(createMeetingControllerProvider.notifier)
      .create(title: _name, guestsAllowed: _guestsAllowed, lobbyEnabled: _lobby);

  Future<void> _copy(CreatedMeeting meeting) async {
    await Clipboard.setData(ClipboardData(text: meeting.link.uri.toString()));
    if (mounted) setState(() => _copied = true);
  }

  void _join(CreatedMeeting meeting) {
    final location = meeting.link.location(home: ref.read(homeServerProvider));
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(location);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final state = ref.watch(createMeetingControllerProvider);
    final created = state.value;
    return AlertDialog(
      title: Text(t.meetings.newMeeting),
      content: SizedBox(
        width: 420,
        child: created != null ? _Created(meeting: created, copied: _copied) : _form(t, state),
      ),
      actions: created != null
          ? [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.meetings.close)),
              OutlinedButton.icon(
                key: const Key('meeting.copy'),
                onPressed: () => _copy(created),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(t.meetings.copy),
              ),
              FilledButton(
                key: const Key('meeting.join'),
                onPressed: () => _join(created),
                child: Text(t.meetings.joinNow),
              ),
            ]
          : [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.meetings.close)),
              FilledButton(
                key: const Key('meeting.create'),
                onPressed: state.isLoading || _name.isEmpty || _tooLong ? null : _create,
                child: state.isLoading
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(t.meetings.create),
              ),
            ],
    );
  }

  Widget _form(Translations t, AsyncValue<CreatedMeeting?> state) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const Key('meeting.title'),
        controller: _title,
        autofocus: true,
        enabled: !state.isLoading,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: t.meetings.titleLabel,
          errorText: _tooLong ? t.meetings.errors.titleTooLong : null,
        ),
        onSubmitted: (_) => _name.isEmpty || _tooLong || state.isLoading ? null : _create(),
      ),
      Gaps.sm,
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t.meetings.guestsAllowed),
        value: _guestsAllowed,
        onChanged: state.isLoading ? null : (on) => setState(() => _guestsAllowed = on),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t.meetings.lobby),
        value: _lobby,
        onChanged: state.isLoading ? null : (on) => setState(() => _lobby = on),
      ),
      if (state.error case final error?) ...[
        Gaps.sm,
        JoinNotice(
          error is JoinFailure && error.code == JoinErrorCode.forbidden
              ? t.meetings.errors.forbidden
              : joinErrorMessage(t, error),
          isError: true,
        ),
      ],
    ],
  );
}

class _Created extends StatelessWidget {
  const _Created({required this.meeting, required this.copied});

  final CreatedMeeting meeting;
  final bool copied;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final c = MeetColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t.meetings.created),
        Gaps.md,
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: c.accent.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(MeetShapes.md),
          ),
          child: SelectableText(
            meeting.link.uri.toString(),
            key: const Key('meeting.link'),
            style: MeetText(c).body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        if (copied) ...[Gaps.sm, JoinNotice(t.meetings.copied)],
      ],
    );
  }
}
