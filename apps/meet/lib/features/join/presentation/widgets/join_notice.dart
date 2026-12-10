import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';

/// Message box above the join button.
class JoinNotice extends StatelessWidget {
  const JoinNotice(this.message, {super.key, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final color = isError ? c.danger : c.accent;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(MeetShapes.md),
        ),
        child: Row(
          children: [
            Icon(isError ? MeetIcons.warning : MeetIcons.info, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: MeetText(c).body.copyWith(color: isError ? color : null)),
            ),
          ],
        ),
      ),
    );
  }
}
