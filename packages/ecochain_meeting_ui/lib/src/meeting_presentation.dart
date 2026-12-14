import 'package:flutter/material.dart';
import 'meet_design.dart';
import 'package:file_selector/file_selector.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'collaboration_canvas.dart';
import 'strings.dart';

/// Shared presentation stage with drawing, native video and fullscreen controls.
class MeetingPresentation extends StatefulWidget {
  /// Builds a live stage from an existing session.
  const MeetingPresentation({super.key, required this.session, this.fullscreen = false});

  /// Session owns media and workspace state.
  final RtcSession session;

  /// Prevents nesting another fullscreen dialog.
  final bool fullscreen;
  @override
  State<MeetingPresentation> createState() => _MeetingPresentationState();
}

class _MeetingPresentationState extends State<MeetingPresentation> {
  Size _videoSize = const Size(1920, 1080);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final session = widget.session;
      final state = session.meetingState;
      final presenter = session.participants.where((p) => p.id == state.presenterId).firstOrNull;
      final track = presenter?.screen;
      return Column(
        children: [
          Container(
            height: 48,
            color: MeetColors.of(context).surface,
            padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
            child: Row(
              children: [
                Icon(
                  state.isBoard ? MeetIcons.board : MeetIcons.presentation,
                  color: MeetColors.of(context).accent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${state.isBoard ? tr('Umumiy doska', 'Общая доска', 'Shared board') : tr('Taqdimot', 'Презентация', 'Presentation')} · ${presenter?.name ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MeetText.of(context).label,
                  ),
                ),
                if (!widget.fullscreen)
                  IconButton(
                    tooltip: tr('To‘liq ekran', 'Полный экран', 'Full screen'),
                    icon: Icon(MeetIcons.fullscreen, size: 18, color: MeetColors.of(context).textSecondary),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => Dialog.fullscreen(
                        backgroundColor: MeetColors.of(context).background,
                        child: SafeArea(
                          child: Column(
                            children: [
                              Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  tooltip: tr('Yopish', 'Закрыть', 'Close'),
                                  onPressed: () => Navigator.pop(context),
                                  icon: Icon(
                                    MeetIcons.exitFullscreen,
                                    size: 20,
                                    color: MeetColors.of(context).textPrimary,
                                  ),
                                ),
                              ),
                              Expanded(child: MeetingPresentation(session: session, fullscreen: true)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (state.presenterId == session.localParticipant?.id || session.isHost)
                  IconButton(
                    tooltip: tr('Taqdimotni yopish', 'Закрыть презентацию', 'Close the presentation'),
                    icon: Icon(MeetIcons.close, size: 18, color: MeetColors.of(context).textSecondary),
                    onPressed: () async {
                      try {
                        if (!state.isBoard && session.screenShareEnabled) {
                          await session.stopScreenShare();
                        } else {
                          await session.meetingAction({'type': 'presentation.end'});
                        }
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                tr(
                                  'Taqdimotni yopib bo‘lmadi.',
                                  'Не удалось закрыть презентацию.',
                                  'Could not close the presentation.',
                                ),
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: CollaborationCanvas(
              state: state,
              participantId: session.localParticipant?.id,
              isHost: session.isHost,
              videoSize: state.isBoard ? const Size(1920, 1080) : _videoSize,
              onAction: (a) async {
                if (a['type'] == 'presentation.pause') {
                  await session.setPresentationPaused(a['paused'] as bool);
                } else {
                  await session.meetingAction(a);
                }
              },
              loadImage: session.archive?.image,
              addImage: session.archive == null
                  ? null
                  : () async {
                      final file = await openFile(
                        acceptedTypeGroups: [
                          XTypeGroup(
                            label: tr('Rasm', 'Изображение', 'Image'),
                            extensions: ['png', 'jpg', 'jpeg'],
                            uniformTypeIdentifiers: ['public.png', 'public.jpeg'],
                          ),
                        ],
                      );
                      if (file == null) return null;
                      if (await file.length() > 5 * 1024 * 1024) throw StateError('image too large');
                      return session.archive!.uploadImage(await file.readAsBytes());
                    },
              pointers: session.pointers,
              names: {for (final p in session.participants) p.id: p.name},
              captureFrame: () async {
                final bytes = await track?.mediaTrack?.captureFrame();
                return bytes?.asUint8List();
              },
              child: state.isBoard
                  ? const ColoredBox(color: Color(0xfff9faf7))
                  : RtcVideoView(
                      track: track,
                      onVideoSizeChanged: (size) {
                        if (mounted && size != _videoSize) setState(() => _videoSize = size);
                      },
                      placeholder: Center(
                        child: Text(
                          tr('Ekran tasviri kutilmoqda…', 'Ожидание изображения экрана…', 'Waiting for the screen…'),
                          style: MeetText.of(context).secondary,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      );
    },
  );
}
