import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';

/// How the user will look: the camera of [preview], or their initial while
/// it is off or cannot be opened.
class JoinPreview extends StatelessWidget {
  const JoinPreview({super.key, required this.preview, required this.cameraOn, required this.name});

  final RtcDevicePreview preview;

  /// Whether the user wants the camera.
  final bool cameraOn;

  /// Shown at the bottom and as the initial.
  final String name;

  @override
  Widget build(BuildContext context) {
    const c = MeetColors.dark;
    final text = MeetText(c);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MeetShapes.lg),
        child: ColoredBox(
          color: c.background,
          child: ListenableBuilder(
            listenable: preview,
            builder: (context, _) {
              final track = cameraOn ? preview.camera : null;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (track != null)
                    RtcVideoView(key: const Key('join.preview'), track: track, mirror: true, cover: true)
                  else
                    _Off(name: name, failed: cameraOn && preview.failed),
                  if (name.isNotEmpty)
                    PositionedDirectional(
                      start: AppSpacing.md,
                      bottom: AppSpacing.md,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: c.background.withValues(alpha: .6),
                          borderRadius: BorderRadius.circular(MeetShapes.sm),
                        ),
                        child: Text(name, style: text.caption.copyWith(color: c.textPrimary)),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Off extends StatelessWidget {
  const _Off({required this.name, required this.failed});

  final String name;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    const c = MeetColors.dark;
    final text = MeetText(c);
    final initial = name.isEmpty ? null : name.characters.first.toUpperCase();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: c.accentSoft,
          child: initial == null
              ? Icon(MeetIcons.cameraOff, color: c.accent)
              : Text(initial, style: text.title.copyWith(fontSize: 28, color: c.accent)),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          failed ? context.t.join.cameraFailed : context.t.join.cameraOff,
          style: text.body.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
