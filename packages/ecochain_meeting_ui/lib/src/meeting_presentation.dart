import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'collaboration_canvas.dart';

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
            color: const Color(0xff182127),
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              children: [
                Icon(
                  state.isBoard ? Icons.draw_outlined : Icons.screen_share_outlined,
                  color: Colors.tealAccent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${state.isBoard ? 'Umumiy doska' : 'Taqdimot'} · ${presenter?.name ?? ''}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                if (!widget.fullscreen)
                  IconButton(
                    tooltip: 'To‘liq ekran',
                    icon: const Icon(Icons.fullscreen, color: Colors.white70),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => Dialog.fullscreen(
                        backgroundColor: const Color(0xff101418),
                        child: SafeArea(
                          child: Column(
                            children: [
                              Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  tooltip: 'Yopish',
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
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
                    tooltip: 'Taqdimotni yopish',
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () async {
                      try {
                        if (!state.isBoard && session.screenShareEnabled) {
                          await session.stopScreenShare();
                        } else {
                          await session.meetingAction({'type': 'presentation.end'});
                        }
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(const SnackBar(content: Text('Taqdimotni yopib bo‘lmadi.')));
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
                          const XTypeGroup(
                            label: 'Rasm',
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
                      placeholder: const Center(
                        child: Text('Ekran tasviri kutilmoqda…', style: TextStyle(color: Colors.white70)),
                      ),
                    ),
            ),
          ),
        ],
      );
    },
  );
}
