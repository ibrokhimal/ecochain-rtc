import 'dart:async';

import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'keep_awake.dart';
import 'meet_design.dart';
import 'screen_source_picker.dart';
import 'meeting_presentation.dart';
import 'meeting_tools_panel.dart';
import 'strings.dart';
import 'tile_layout.dart';

/// The in-call screen: top bar, stage (gallery / spotlight / presentation)
/// and the control dock. Drawn with the Messenger design system in its dark
/// variant, whatever the app theme is.
///
/// The view never owns the session. Popping the route that shows it (for
/// example to go back to a chat) leaves the call running; only the leave
/// button or the host ending the meeting stops it. Opening a new
/// [MeetingView] for the same session shows the call as it is.
///
/// The screen does not auto-lock while the view shows an active call.
///
/// [onMinimize] adds a back/minimize button, used by apps that embed the
/// meeting next to other screens.
///
/// ```dart
/// Navigator.of(context).push(MaterialPageRoute(
///   builder: (_) => MeetingView(session: controller.session, onMinimize: Navigator.of(context).pop),
/// ));
/// ```
class MeetingView extends StatelessWidget {
  /// Creates the view.
  const MeetingView({
    super.key,
    required this.session,
    this.onMinimize,
    this.title = 'Ecochain Meet',
    this.inviteLink,
    this.languages,
  });

  /// Session to show.
  final RtcSession session;

  /// Called by the minimize button; hidden when `null`.
  final VoidCallback? onMinimize;

  /// Top bar title.
  final String title;

  /// Link others join this meeting with. The top bar copies it; hidden when `null`.
  final Uri? inviteLink;

  /// Language choice of the app, shown in the settings panel; hidden when `null`.
  final MeetingLanguages? languages;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: MeetingStrings.languageListenable,
    builder: (context, _, _) => _build(context),
  );
  Widget _build(BuildContext context) => Theme(
    data: meetingTheme(brightness: Brightness.dark),
    child: _MeetingScreen(
      session: session,
      onMinimize: onMinimize,
      title: title,
      inviteLink: inviteLink,
      languages: languages,
    ),
  );
}

class _MeetingScreen extends StatefulWidget {
  const _MeetingScreen({
    required this.session,
    required this.onMinimize,
    required this.title,
    required this.inviteLink,
    required this.languages,
  });

  final RtcSession session;
  final VoidCallback? onMinimize;
  final String title;
  final Uri? inviteLink;
  final MeetingLanguages? languages;

  @override
  State<_MeetingScreen> createState() => _MeetingScreenState();
}

class _MeetingScreenState extends State<_MeetingScreen> {
  String? _pinned;
  String? _notice;

  /// Panel open at the side on wide screens.
  MeetingPanel? _panel;
  DateTime? _since;
  StreamSubscription<RtcEvent>? _events;

  final _keepAwake = KeepAwake();

  RtcSession get _session => widget.session;

  void _onSession() {
    _keepAwake.set(_session.isActive);
    if (_session.connectionState == RtcConnectionState.connected) _since ??= DateTime.now();
    _onLocalRecordings();
  }

  /// Last seen [RtcSession.localRecordings], to tell what changed.
  Map<String, RtcLocalRecordingStatus>? _recorders;
  bool _cancellingRequest = false;

  void _onLocalRecordings() {
    final before = _recorders;
    final me = _session.localParticipant?.id;
    final now = {for (final r in _session.localRecordings) r.participantId: r.status};
    _recorders = now;
    // The badge shows what was there before we came.
    if (before == null || !_session.isActive || mapEquals(before, now)) return;
    for (final r in _session.localRecordings) {
      if (r.participantId == me || before[r.participantId] == r.status) continue;
      if (r.status == RtcLocalRecordingStatus.recording) _announce(MeetingStrings.recordsHere([r.name]));
      if (r.status == RtcLocalRecordingStatus.requested) _announce(MeetingStrings.wantsToRecord(r.name));
    }
    if (_session.isHost) return;
    switch ((before[me], now[me])) {
      case (RtcLocalRecordingStatus.requested, RtcLocalRecordingStatus.allowed):
        _afterFrame(_recordingAllowed);
      case (RtcLocalRecordingStatus.requested, null) when !_cancellingRequest:
        _announce(MeetingStrings.recordingDenied);
      case (RtcLocalRecordingStatus.allowed || RtcLocalRecordingStatus.recording, null):
        _announce(MeetingStrings.recordingRevoked);
      default:
    }
  }

  /// The session may notify while widgets are being built.
  void _afterFrame(VoidCallback action) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) action();
      })
      ..ensureVisualUpdate();
  }

  void _announce(String text) => _afterFrame(() => _showNotice(text));

  void _recordingAllowed() {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10),
        content: Text(MeetingStrings.recordingAllowed),
        action: SnackBarAction(
          label: MeetingStrings.startRecordingNow,
          onPressed: () {
            if (mounted && !_session.localRecordingActive) unawaited(_recordHere());
          },
        ),
      ),
    );
  }

  /// Asks the hosts for permission, or takes the request back.
  Future<void> _askToRecord() => _run(() async {
    if (_session.ownLocalRecording == null) {
      await _session.requestLocalRecording();
      if (mounted) _showNotice(MeetingStrings.recordRequestSent);
      return;
    }
    _cancellingRequest = true;
    try {
      await _session.cancelLocalRecordingRequest();
    } finally {
      _cancellingRequest = false;
    }
  });

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSession);
    _onSession();
    _events = _session.events.listen((event) {
      if (event is RtcParticipantJoined && mounted) {
        _showNotice(
          tr(
            '${event.participant.name} qöşildi',
            '${event.participant.name} присоединился(-ась)',
            '${event.participant.name} joined',
          ),
        );
      }
      if (event is RtcLocalRecordingEnded && mounted) _recordingSaved(event);
      if (event is RtcReaction && mounted) {
        final name =
            _session.participants.where((p) => p.id == event.participantId).firstOrNull?.name ??
            tr('Iştirokçi', 'Участник', 'Participant');
        _showNotice(
          '$name ${switch (event.reaction) {
            'clap' => '👏',
            'heart' => '❤️',
            _ => '👍',
          }}',
        );
      }
    });
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    _keepAwake.set(false);
    unawaited(_events?.cancel());
    super.dispose();
  }

  void _showNotice(String text) {
    setState(() => _notice = text);
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted && _notice == text) setState(() => _notice = null);
    });
  }

  /// Asks where to save, then records the meeting to a file on this computer.
  Future<void> _recordHere() => _run(() async {
    if (_session.localRecordingActive) return _session.stopLocalRecording();
    final location = await getSaveLocation(
      suggestedName: localRecordingName(widget.title, DateTime.now()),
      acceptedTypeGroups: const [
        XTypeGroup(label: 'MP4', extensions: ['mp4'], uniformTypeIdentifiers: ['public.mpeg-4']),
      ],
    );
    if (location == null || !mounted) return;
    try {
      await _session.startLocalRecording(location.path);
    } on RtcException catch (e) {
      if (e.code != RtcErrorCode.permissionDenied) rethrow;
      if (mounted) _showNotice(MeetingStrings.localRecordingDenied);
    }
  });

  /// A snack bar, because it has to outlive this screen when the meeting ended.
  void _recordingSaved(RtcLocalRecordingEnded event) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10),
        content: Text(event.error == null ? MeetingStrings.localRecordingSaved : MeetingStrings.localRecordingCut),
        action: SnackBarAction(
          label: MeetingStrings.showInFolder,
          onPressed: () => unawaited(RtcSession.revealLocalRecording(event.path)),
        ),
      ),
    );
  }

  Future<void> _copyInviteLink(Uri link) async {
    await Clipboard.setData(ClipboardData(text: link.toString()));
    if (mounted) _showNotice(MeetingStrings.linkCopied);
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on RtcException catch (e) {
      if (mounted) _showNotice(MeetingStrings.error(e.code));
    }
  }

  bool get _wide => MediaQuery.sizeOf(context).width >= 1000;

  /// Opens [panel]: at the side on wide screens (again closes it), else in a sheet.
  void _open(MeetingPanel panel) {
    if (_wide) {
      setState(() => _panel = _panel == panel ? null : panel);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(MeetShapes.lg))),
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .85,
        child: MeetingToolsPanel(
          session: _session,
          panel: panel,
          languages: widget.languages,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  Future<void> _share() async {
    if (_session.screenShareEnabled) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(tr('Ekran ulaşiş', 'Показ экрана', 'Screen sharing')),
          contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
          children: [
            _DialogOption(
              icon: MeetIcons.share,
              label: tr('Boşqa oyna yoki monitor', 'Другое окно или монитор', 'Another window or screen'),
              value: 'switch',
            ),
            if (_session.supportsMeetingTools)
              _DialogOption(
                icon: _session.meetingState.paused ? MeetIcons.playSmall : MeetIcons.hourglass,
                label: _session.meetingState.paused
                    ? tr('Davom etiş', 'Продолжить', 'Resume')
                    : tr('Vaqtinça yaşiriş', 'Временно скрыть', 'Hide for now'),
                value: 'pause',
              ),
            _DialogOption(
              icon: MeetIcons.stopShare,
              label: tr('Ulaşişni töxtatiş', 'Остановить показ', 'Stop sharing'),
              value: 'stop',
              danger: true,
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      if (choice == 'stop') return _run(_session.stopScreenShare);
      if (choice == 'pause') return _run(() => _session.setPresentationPaused(!_session.meetingState.paused));
    }
    if (!mounted) return;
    switch (_session.screenShareSupport) {
      case RtcScreenShareSupport.appPicker:
        final source = await showScreenSourcePicker(context, load: _session.listScreenSources);
        if (source != null && mounted) await _capture(source.id);
      case RtcScreenShareSupport.browserPicker:
        await _capture(null);
      case RtcScreenShareSupport.unsupported:
        break; // No share button, and the offer card cannot be accepted.
    }
  }

  /// Shares [sourceId], or what the user picks in the browser when `null`.
  Future<void> _capture(String? sourceId) => _run(() async {
    try {
      await (_session.screenShareEnabled
          ? _session.switchScreenShare(sourceId)
          : _session.startScreenShare(desktopSourceId: sourceId));
    } on RtcException catch (e) {
      if (e.code != RtcErrorCode.permissionDenied) rethrow;
      if (mounted) _showNotice(MeetingStrings.screenShareDenied);
    }
  });

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        final session = _session;
        final participants = session.participants;
        final pinned = participants.where((p) => p.id == _pinned).firstOrNull;
        final presenter = participants.where((p) => p.screen != null && !p.screen!.muted).firstOrNull;
        // Two people: the other one fills the stage and we float on top of it.
        final remote = participants.where((p) => !p.isLocal).firstOrNull;
        final duo = presenter == null && participants.length == 2 && participants.any((p) => p.isLocal);
        final spotlight = presenter ?? pinned ?? (duo ? remote : null);
        final gallery = [
          for (final p in participants)
            if (p.id != spotlight?.id || presenter != null) p,
        ];
        final hands = session.supportsMeetingTools
            ? {for (final h in session.meetingState.items('hands')) h['participant_id'] as String?}
            : const <String?>{};
        _reportLayout(gallery, spotlight);
        final offered =
            session.localParticipant != null &&
            (session.meetingState.data['presentation_offer'] as Map?)?['participant_id'] ==
                session.localParticipant?.id;
        final sidePanel = _wide ? _panel : null;

        final Widget content;
        if (session.connectionState == RtcConnectionState.disconnected) {
          content = _StageMessage(
            icon: MeetIcons.ended,
            title: MeetingStrings.reason(session.disconnectReason),
            tone: c.textSecondary,
          );
        } else if (session.waitingForAdmission) {
          content = _StageMessage(
            icon: MeetIcons.hourglass,
            title: tr(
              'Mezbon ruxsati kutilmoqda…',
              'Ожидание разрешения организатора…',
              'Waiting for the host to let you in…',
            ),
            subtitle: tr(
              'Hozirça mikrofon va kamera ulaşilmayapti.',
              'Микрофон и камера пока не передаются.',
              'Your microphone and camera are not shared yet.',
            ),
            loading: true,
          );
        } else if (session.supportsMeetingTools && session.meetingState.presentation != null) {
          content = Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(MeetShapes.lg),
              child: MeetingPresentation(session: session),
            ),
          );
        } else {
          content = _Stage(
            spotlight: spotlight,
            showScreen: presenter != null,
            duo: duo,
            gallery: gallery,
            hands: hands,
            onTap: (p) => setState(() => _pinned = _pinned == p.id ? null : p.id),
            pinnedId: _pinned,
          );
        }

        return Scaffold(
          backgroundColor: c.background,
          body: SafeArea(
            child: Column(
              children: [
                _TopBar(
                  title: widget.title,
                  session: session,
                  since: _since,
                  onMinimize: widget.onMinimize,
                  openPanel: sidePanel,
                  onPanel: _open,
                  onCopyLink: switch (widget.inviteLink) {
                    final link? => () => unawaited(_copyInviteLink(link)),
                    null => null,
                  },
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(child: content),
                            if (session.supportsCaptions && session.captionsState['status'] != null)
                              Positioned(left: 16, right: 16, bottom: 12, child: _Captions(session: session)),
                            Positioned(
                              left: 16,
                              right: 16,
                              top: 12,
                              child: Column(
                                children: [
                                  _StatusToast(session: session, notice: _notice),
                                  if (offered)
                                    _OfferCard(
                                      onAccept: session.screenShareSupport == RtcScreenShareSupport.unsupported
                                          ? null
                                          : _share,
                                      onDecline: () => _run(() async {
                                        await session.meetingAction({'type': 'presentation.decline'});
                                      }),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (sidePanel != null)
                        Container(
                          width: 360,
                          decoration: BoxDecoration(
                            color: c.surface,
                            border: Border(left: BorderSide(color: c.divider)),
                          ),
                          child: MeetingToolsPanel(
                            key: ValueKey(sidePanel),
                            session: session,
                            panel: sidePanel,
                            languages: widget.languages,
                            onClose: () => setState(() => _panel = null),
                          ),
                        ),
                    ],
                  ),
                ),
                _Controls(
                  session: session,
                  onError: _run,
                  onShare: _share,
                  onRecordHere: _recordHere,
                  onAskToRecord: _askToRecord,
                  hands: hands,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<String>? _lastVisible;
  String? _lastPinned;

  void _reportLayout(List<RtcParticipant> gallery, RtcParticipant? spotlight) {
    final visible = [
      for (final p in gallery)
        if (!p.isLocal) p.id,
    ];
    if (listEquals(visible, _lastVisible) && _lastPinned == spotlight?.id) return;
    _lastVisible = visible;
    _lastPinned = spotlight?.id;
    _session.setVideoLayout(visibleParticipantIds: visible, pinnedParticipantId: spotlight?.id);
  }
}

// ─── Top bar ────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.session,
    required this.since,
    required this.onMinimize,
    required this.openPanel,
    required this.onPanel,
    required this.onCopyLink,
  });

  final String title;
  final RtcSession session;
  final DateTime? since;
  final VoidCallback? onMinimize;
  final MeetingPanel? openPanel;
  final void Function(MeetingPanel panel) onPanel;
  final VoidCallback? onCopyLink;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    final recording = session.recordingState;
    final count = session.participants.length;
    final compact = MediaQuery.sizeOf(context).width < 560;
    final recorders = [
      for (final r in session.localRecordings)
        if (r.status == RtcLocalRecordingStatus.recording && r.participantId != session.localParticipant?.id) r.name,
    ];
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(bottom: BorderSide(color: c.divider)),
      ),
      padding: EdgeInsetsDirectional.only(start: onMinimize == null ? 16 : 4, end: 8),
      child: Row(
        children: [
          if (onMinimize != null) ...[
            _BarButton(
              icon: MeetIcons.back,
              tooltip: tr('Çatga qaytiş', 'Вернуться в чат', 'Back to chat'),
              onPressed: onMinimize,
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.title),
                const SizedBox(height: 1),
                Row(
                  children: [
                    if (since != null && session.connectionState == RtcConnectionState.connected) ...[
                      _Elapsed(
                        since: since!,
                        style: text.caption.copyWith(fontFeatures: _tabular),
                      ),
                      Text('  ·  ', style: text.caption.copyWith(color: c.textTertiary)),
                    ],
                    Flexible(
                      child: Text(
                        '$count ${MeetingStrings.participants.toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.caption,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (recording?.isProcessing == true)
            MeetPill(
              label: compact
                  ? tr('Yozuv', 'Запись', 'Recording')
                  : tr('Yozuv tayyorlanmoqda', 'Запись готовится', 'Preparing the recording'),
              icon: MeetIcons.hourglass,
              color: c.warning,
              background: c.warning.withValues(alpha: .14),
            )
          else if (recording?.isActive == true)
            MeetPill(
              label: compact ? 'REC' : tr('Yozilmoqda', 'Идёт запись', 'Recording'),
              dot: true,
              color: c.danger,
              background: c.danger.withValues(alpha: .14),
            ),
          if (session.localRecordingActive) ...[
            const SizedBox(width: 6),
            MeetPill(
              label: compact ? 'REC' : MeetingStrings.recordingHere,
              dot: true,
              color: c.danger,
              background: c.danger.withValues(alpha: .14),
            ),
          ],
          // One "REC" is enough where there is no room for names.
          if (recorders.isNotEmpty && !(compact && (session.localRecordingActive || recording?.isActive == true))) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: MeetingStrings.recordsHere([recorders.join(', ')]),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compact ? 80 : 240),
                child: MeetPill(
                  label: compact ? 'REC' : MeetingStrings.recordsHere(recorders),
                  dot: true,
                  color: c.danger,
                  background: c.danger.withValues(alpha: .14),
                ),
              ),
            ),
          ],
          const SizedBox(width: 6),
          _BarButton(
            icon: MeetIcons.people,
            tooltip: MeetingStrings.users,
            onPressed: () => onPanel(MeetingPanel.users),
            active: openPanel == MeetingPanel.users,
            badge: session.supportsMeetingTools ? meetingUsersAttention(session) : 0,
          ),
          if (session.supportsMeetingTools)
            _BarButton(
              icon: MeetIcons.materials,
              tooltip: MeetingStrings.materials,
              onPressed: () => onPanel(MeetingPanel.materials),
              active: openPanel == MeetingPanel.materials,
            ),
          if (onCopyLink != null)
            _BarButton(icon: MeetIcons.link, tooltip: MeetingStrings.copyLink, onPressed: onCopyLink),
          _BarButton(
            icon: MeetIcons.settings,
            tooltip: MeetingStrings.settings,
            onPressed: () => onPanel(MeetingPanel.settings),
            active: openPanel == MeetingPanel.settings,
          ),
        ],
      ),
    );
  }
}

const _tabular = [FontFeature.tabularFigures()];

/// Time since the call connected: 04:12, 1:04:12.
class _Elapsed extends StatefulWidget {
  const _Elapsed({required this.since, required this.style});

  final DateTime since;
  final TextStyle style;

  @override
  State<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends State<_Elapsed> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().difference(widget.since);
    String two(int v) => v.toString().padLeft(2, '0');
    final mm = '${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    return Text(d.inHours > 0 ? '${d.inHours}:$mm' : mm, style: widget.style);
  }
}

/// Round icon button of a bar, like Messenger's `AppIconButton`.
class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    this.badge = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool active;

  /// Count of things waiting for the user; a highlighted number when above 0.
  final int badge;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final fg = active ? c.accent : c.textSecondary;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? c.accentSoft : Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          hoverColor: c.hover,
          child: SizedBox.square(
            dimension: 40,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 20, color: onPressed == null ? fg.withValues(alpha: .4) : fg),
                if (badge > 0)
                  PositionedDirectional(
                    top: 3,
                    end: 1,
                    child: Container(
                      key: const Key('meeting.barBadge'),
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.warning,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: c.surface, width: 1.5),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: const TextStyle(
                          color: Color(0xFF1A1200),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Stage overlays ─────────────────────────────────────────────────────────

/// Connection problems and short notices, floating over the top of the stage.
class _StatusToast extends StatelessWidget {
  const _StatusToast({required this.session, required this.notice});

  final RtcSession session;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final state = session.connectionState;
    final busy = state == RtcConnectionState.reconnecting || state == RtcConnectionState.connecting;
    final (Color? tone, IconData? icon, String? text) = switch (state) {
      RtcConnectionState.connecting => (c.accent, null, MeetingStrings.state(state)),
      RtcConnectionState.reconnecting => (c.warning, null, MeetingStrings.state(state)),
      // The stage itself says why the meeting ended.
      RtcConnectionState.disconnected => (null, null, null),
      _ when session.sendingPaused => (
        c.warning,
        MeetIcons.warning,
        MeetingStrings.paused(session.sendPauseReasons.last),
      ),
      _ => switch (session.lastError) {
        // A device that failed to open is shown until the next successful
        // toggle, so a silently missing camera is never a mystery.
        final error? when notice == null => (c.danger, MeetIcons.warning, MeetingStrings.error(error.code)),
        _ => (null, null, notice),
      },
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: text == null
          ? const SizedBox.shrink()
          : ConstrainedBox(
              key: ValueKey(text),
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Color.alphaBlend((tone ?? c.textPrimary).withValues(alpha: .14), c.surface),
                  borderRadius: BorderRadius.circular(MeetShapes.md),
                  border: Border.all(color: (tone ?? c.border).withValues(alpha: tone == null ? 1 : .45)),
                  boxShadow: [BoxShadow(color: c.shadow, blurRadius: 16, offset: const Offset(0, 4))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (busy)
                      SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: tone))
                    else if (icon != null)
                      Icon(icon, size: 16, color: tone),
                    if (busy || icon != null) const SizedBox(width: 10),
                    Flexible(child: Text(text, style: MeetText(c).body)),
                  ],
                ),
              ),
            ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.onAccept, required this.onDecline});

  /// `null` when this device cannot share its screen.
  final VoidCallback? onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(MeetShapes.lg),
            border: Border.all(color: c.border),
            boxShadow: [BoxShadow(color: c.shadow, blurRadius: 20, offset: const Offset(0, 6))],
          ),
          child: Row(
            children: [
              _IconBadge(icon: MeetIcons.presentation, color: c.accent, background: c.accentSoft),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  onAccept == null
                      ? MeetingStrings.screenShareUnsupported
                      : tr(
                          'Sizga taqdimot qiliş taklif qilindi.',
                          'Вам предложили провести презентацию.',
                          'You were invited to present.',
                        ),
                  style: MeetText(c).bodyStrong,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: onDecline, child: Text(tr('Rad etiş', 'Отклонить', 'Decline'))),
              if (onAccept != null) ...[
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: onAccept,
                  child: Text(tr('Manbani tanlaş', 'Выбрать источник', 'Choose a source')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Captions extends StatelessWidget {
  const _Captions({required this.session});

  final RtcSession session;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    final status = session.captionsState['status'];
    final live = status == 'running';
    final rows = session.captionSegments.reversed.take(2).toList().reversed;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(color: c.overlay, borderRadius: BorderRadius.circular(MeetShapes.md)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (live) ...[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: c.danger, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                  ] else ...[
                    Icon(MeetIcons.captions, size: 13, color: c.textSecondary),
                    const SizedBox(width: 6),
                  ],
                  Text(switch (status) {
                    'starting' => tr('Transkript boşlanmoqda…', 'Расшифровка запускается…', 'Starting the transcript…'),
                    'running' => tr('Jonli transkript', 'Живая расшифровка', 'Live transcript'),
                    'stopping' => tr(
                      'Transkript yakunlanmoqda…',
                      'Расшифровка завершается…',
                      'Finishing the transcript…',
                    ),
                    'failed' => tr(
                      'Transkriptni tayyorlab bölmadi',
                      'Не удалось подготовить расшифровку',
                      'Could not prepare the transcript',
                    ),
                    _ => tr('Transkript saqlandi', 'Расшифровка сохранена', 'Transcript saved'),
                  }, style: text.micro.copyWith(color: c.textSecondary, letterSpacing: .3)),
                ],
              ),
              for (final row in rows) ...[
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${row['name']}  ',
                        style: text.bodyStrong.copyWith(color: MeetColors.avatarColor('${row['name']}')),
                      ),
                      TextSpan(
                        text: '${row['text']}',
                        style: text.body.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered state of an empty stage (waiting room, ended meeting).
class _StageMessage extends StatelessWidget {
  const _StageMessage({required this.icon, required this.title, this.subtitle, this.loading = false, this.tone});

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool loading;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _IconBadge(icon: icon, color: tone ?? c.accent, background: c.surfaceAlt, size: 72, iconSize: 30),
                  if (loading)
                    SizedBox.square(dimension: 72, child: CircularProgressIndicator(strokeWidth: 2, color: c.accent)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(title, textAlign: TextAlign.center, style: text.subtitle),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, textAlign: TextAlign.center, style: text.secondary),
            ],
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.color,
    required this.background,
    this.size = 36,
    this.iconSize = 18,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: Icon(icon, size: iconSize, color: color),
  );
}

class _DialogOption extends StatelessWidget {
  const _DialogOption({required this.icon, required this.label, required this.value, this.danger = false});

  final IconData icon;
  final String label;
  final String value;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return SimpleDialogOption(
      onPressed: () => Navigator.pop(context, value),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: danger ? c.danger : c.textSecondary),
          const SizedBox(width: 14),
          Text(label, style: MeetText(c).body.copyWith(color: danger ? c.danger : null)),
        ],
      ),
    );
  }
}

// ─── Stage ──────────────────────────────────────────────────────────────────

class _Stage extends StatelessWidget {
  const _Stage({
    required this.spotlight,
    required this.showScreen,
    required this.duo,
    required this.gallery,
    required this.hands,
    required this.onTap,
    required this.pinnedId,
  });

  final RtcParticipant? spotlight;
  final bool showScreen;

  /// Float the gallery's only participant over the spotlight.
  final bool duo;
  final List<RtcParticipant> gallery;
  final Set<String?> hands;
  final ValueChanged<RtcParticipant> onTap;
  final String? pinnedId;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final spot = spotlight;
        if (spot == null) return _Gallery(participants: gallery, hands: hands, onTap: onTap, pinnedId: pinnedId);
        final tile = ParticipantTile(
          participant: spot,
          showScreen: showScreen,
          onTap: () => onTap(spot),
          pinned: spot.id == pinnedId,
          handRaised: hands.contains(spot.id),
        );
        final main = Padding(padding: const EdgeInsets.all(_pad), child: tile);
        if (gallery.isEmpty) return main;
        if (duo) {
          final other = gallery.single;
          return Stack(
            fit: StackFit.expand,
            children: [
              main,
              _Floating(
                child: ParticipantTile(
                  participant: other,
                  onTap: () => onTap(other),
                  compact: true,
                  handRaised: hands.contains(other.id),
                ),
              ),
            ],
          );
        }
        final strip = _Strip(
          participants: gallery,
          hands: hands,
          onTap: onTap,
          pinnedId: pinnedId,
          axis: wide ? Axis.vertical : Axis.horizontal,
        );
        // Desktop: spotlight left, strip right. Mobile: spotlight on top.
        return wide
            ? Row(
                children: [
                  Expanded(flex: 3, child: main),
                  SizedBox(width: 220, child: strip),
                ],
              )
            : Column(
                children: [
                  Expanded(flex: 3, child: main),
                  SizedBox(height: 160, child: strip),
                ],
              );
      },
    );
  }
}

const _gap = 8.0;
const _pad = 12.0;

class _Gallery extends StatelessWidget {
  const _Gallery({required this.participants, required this.hands, required this.onTap, required this.pinnedId});

  final List<RtcParticipant> participants;
  final Set<String?> hands;
  final ValueChanged<RtcParticipant> onTap;
  final String? pinnedId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(_pad),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final area = constraints.biggest;
          final count = participants.length;
          final grid = tileGrid(count: count, area: area, gap: _gap);
          if (grid.scrolls) {
            return Center(
              child: SizedBox(
                width: grid.columns * (grid.tile.width + _gap) - _gap,
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: count,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: grid.columns,
                    mainAxisSpacing: _gap,
                    crossAxisSpacing: _gap,
                    childAspectRatio: grid.tile.aspectRatio,
                  ),
                  itemBuilder: (context, index) => _tile(participants[index], onTap, pinnedId, hands),
                ),
              ),
            );
          }
          final rects = tileRects(count: count, area: area, columns: grid.columns, tile: grid.tile, gap: _gap);
          return Stack(
            children: [
              for (final (i, p) in participants.indexed)
                Positioned.fromRect(key: ValueKey(p.id), rect: rects[i], child: _tile(p, onTap, pinnedId, hands)),
            ],
          );
        },
      ),
    );
  }
}

/// A single line of small tiles next to the spotlight.
class _Strip extends StatelessWidget {
  const _Strip({
    required this.participants,
    required this.hands,
    required this.onTap,
    required this.pinnedId,
    required this.axis,
  });

  final List<RtcParticipant> participants;
  final Set<String?> hands;
  final ValueChanged<RtcParticipant> onTap;
  final String? pinnedId;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      scrollDirection: axis,
      padding: axis == Axis.vertical
          ? const EdgeInsets.fromLTRB(0, _pad - _gap / 2, _pad - _gap / 2, _pad - _gap / 2)
          : const EdgeInsets.fromLTRB(_pad - _gap / 2, 0, _pad - _gap / 2, _pad - _gap / 2),
      itemCount: participants.length,
      itemBuilder: (context, index) => Padding(
        key: ValueKey(participants[index].id),
        padding: const EdgeInsets.all(_gap / 2),
        child: AspectRatio(
          aspectRatio: axis == Axis.vertical ? 16 / 9 : 3 / 4,
          child: _tile(participants[index], onTap, pinnedId, hands, compact: true),
        ),
      ),
    );
  }
}

Widget _tile(
  RtcParticipant p,
  ValueChanged<RtcParticipant> onTap,
  String? pinnedId,
  Set<String?> hands, {
  bool compact = false,
}) => ParticipantTile(
  key: ValueKey(p.id),
  participant: p,
  onTap: () => onTap(p),
  pinned: p.id == pinnedId,
  compact: compact,
  handRaised: hands.contains(p.id),
);

/// The small picture of a two-person call. It can be dragged and settles in
/// the nearest corner.
class _Floating extends StatefulWidget {
  const _Floating({required this.child});

  final Widget child;

  @override
  State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends State<_Floating> {
  static const _margin = 24.0;

  Alignment _corner = Alignment.bottomRight;
  Offset? _drag;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = floatingTileSize(constraints.biggest);
        final room = Rect.fromLTRB(
          _margin,
          _margin,
          constraints.maxWidth - size.width - _margin,
          constraints.maxHeight - size.height - _margin,
        );
        if (room.width < 0 || room.height < 0) return const SizedBox.shrink();
        final at = _drag ?? _corner.withinRect(room);
        return Stack(
          children: [
            AnimatedPositioned(
              duration: _drag == null ? const Duration(milliseconds: 220) : Duration.zero,
              curve: Curves.easeOutCubic,
              left: at.dx,
              top: at.dy,
              width: size.width,
              height: size.height,
              child: GestureDetector(
                onPanStart: (_) => setState(() => _drag = at),
                onPanUpdate: (d) => setState(() {
                  final next = (_drag ?? at) + d.delta;
                  _drag = Offset(next.dx.clamp(room.left, room.right), next.dy.clamp(room.top, room.bottom));
                }),
                onPanEnd: (_) => setState(() {
                  final p = _drag ?? at;
                  _corner = Alignment(p.dx < room.center.dx ? -1 : 1, p.dy < room.center.dy ? -1 : 1);
                  _drag = null;
                }),
                onPanCancel: () => setState(() => _drag = null),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(MeetShapes.md),
                    border: Border.all(color: c.border),
                    boxShadow: [BoxShadow(color: c.shadow, blurRadius: 24, offset: const Offset(0, 8))],
                  ),
                  child: widget.child,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One participant: video or avatar, name with a muted marker, raised hand,
/// pin and connection indicators. Ringed in the accent colour while speaking.
class ParticipantTile extends StatefulWidget {
  /// Creates a tile.
  const ParticipantTile({
    super.key,
    required this.participant,
    this.showScreen = false,
    this.onTap,
    this.pinned = false,
    this.compact = false,
    this.handRaised = false,
  });

  /// Who to show.
  final RtcParticipant participant;

  /// Show the screen share instead of the camera.
  final bool showScreen;

  /// Tap handler (pin/unpin).
  final VoidCallback? onTap;

  /// Draw the pinned marker.
  final bool pinned;

  /// Smaller avatar and labels, for small tiles.
  final bool compact;

  /// Draw the raised-hand marker.
  final bool handRaised;

  @override
  State<ParticipantTile> createState() => _ParticipantTileState();
}

class _ParticipantTileState extends State<ParticipantTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    final p = widget.participant;
    final compact = widget.compact;
    final track = widget.showScreen ? p.screen : p.camera;
    final radius = BorderRadius.circular(compact ? MeetShapes.md : MeetShapes.lg);
    final tint = MeetColors.avatarColor(p.identity);
    final label = p.isLocal ? '${p.name} ${MeetingStrings.you}' : p.name;

    return MouseRegion(
      cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(color: c.surface, borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: p.isSpeaking
                  ? c.accent
                  : _hover
                  ? c.border
                  : Colors.transparent,
              width: p.isSpeaking ? 2.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RtcVideoView(
                track: track,
                mirror: p.isLocal && !widget.showScreen,
                placeholder: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.1,
                      colors: [Color.alphaBlend(tint.withValues(alpha: .16), c.surface), c.surface],
                    ),
                  ),
                  child: Center(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final size = (box.biggest.shortestSide * .38).clamp(28.0, compact ? 56.0 : 96.0);
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: p.isSpeaking ? c.accent.withValues(alpha: .6) : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: MeetAvatar(name: p.name, seed: p.identity, size: size),
                        );
                      },
                    ),
                  ),
                ),
              ),
              Positioned(
                left: compact ? 6 : 10,
                bottom: compact ? 6 : 10,
                right: compact ? 6 : 10,
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 3 : 4),
                        decoration: BoxDecoration(color: c.overlay, borderRadius: BorderRadius.circular(MeetShapes.sm)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!p.microphoneOn) ...[
                              Icon(MeetIcons.micOff, size: compact ? 12 : 14, color: c.danger),
                              const SizedBox(width: 5),
                            ],
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.label.copyWith(color: Colors.white, fontSize: compact ? 11.5 : 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: compact ? 6 : 10,
                left: compact ? 6 : 10,
                child: Row(
                  children: [
                    if (widget.handRaised)
                      _TileBadge(icon: MeetIcons.hand, color: const Color(0xFF1A1200), background: c.warning),
                    if (widget.pinned && !widget.showScreen) ...[
                      if (widget.handRaised) const SizedBox(width: 6),
                      _TileBadge(icon: MeetIcons.pin, color: Colors.white, background: c.overlay),
                    ],
                  ],
                ),
              ),
              if (!p.connected)
                Positioned(
                  top: compact ? 6 : 10,
                  right: compact ? 6 : 10,
                  child: _TileBadge(icon: MeetIcons.offline, color: c.warning, background: c.overlay),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileBadge extends StatelessWidget {
  const _TileBadge({required this.icon, required this.color, required this.background});

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(MeetShapes.sm)),
    child: Icon(icon, size: 14, color: color),
  );
}

// ─── Control dock ───────────────────────────────────────────────────────────

/// Suggested file name: the meeting title without characters file systems reject.
@visibleForTesting
String localRecordingName(String title, DateTime at) {
  final name = title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${name.isEmpty ? 'Ecochain Meet' : name} ${at.year}-${two(at.month)}-${two(at.day)} '
      '${two(at.hour)}.${two(at.minute)}.mp4';
}

enum _Tone { normal, off, active, danger }

class _Controls extends StatelessWidget {
  const _Controls({
    required this.session,
    required this.onError,
    required this.onShare,
    required this.onRecordHere,
    required this.onAskToRecord,
    required this.hands,
  });

  final RtcSession session;
  final VoidCallback onShare;
  final VoidCallback onRecordHere;
  final VoidCallback onAskToRecord;
  final Set<String?> hands;
  final Future<void> Function(Future<void> Function()) onError;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final active = session.connectionState == RtcConnectionState.connected;
    final canSend = active && !session.sendingPaused;
    final mobile = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
    final size = MediaQuery.sizeOf(context);
    final labels = size.width >= 720 && size.height >= 560;
    final captionsOn = ['starting', 'running'].contains(session.captionsState['status']);
    final recordingOn = session.recordingState?.isActive == true;
    final recordingHere = session.localRecordingActive;
    final ownRecording = session.ownLocalRecording?.status;
    final mayRecordHere =
        session.isHost || recordingHere || (ownRecording != null && ownRecording != RtcLocalRecordingStatus.requested);
    final handUp = hands.contains(session.localParticipant?.id);
    final sharing = session.screenShareEnabled;

    final hostTools = <_MenuEntry>[
      if (session.isHost && session.supportsCaptions)
        _MenuEntry(
          icon: MeetIcons.captions,
          label: captionsOn
              ? tr('Transkriptni töxtatiş', 'Остановить расшифровку', 'Stop the transcript')
              : tr('Jonli transkript', 'Живая расшифровка', 'Live transcript'),
          enabled: active && session.captionsState['status'] != 'stopping',
          onSelected: () => onError(captionsOn ? session.stopCaptions : session.startCaptions),
        ),
      if (session.isHost && session.supportsRecording)
        _MenuEntry(
          icon: recordingOn ? MeetIcons.stopRecord : MeetIcons.record,
          label: recordingOn
              ? tr('Yozuvni töxtatiş', 'Остановить запись', 'Stop recording')
              : tr('Yozib oliş', 'Записать', 'Record'),
          enabled: active && session.recordingState?.isProcessing != true,
          danger: !recordingOn,
          onSelected: () => onError(recordingOn ? session.stopRecording : session.startRecording),
        ),
      if (session.supportsLocalRecording && !mayRecordHere)
        _MenuEntry(
          icon: ownRecording == null ? MeetIcons.record : MeetIcons.close,
          label: ownRecording == null ? MeetingStrings.askToRecordHere : MeetingStrings.cancelRecordRequest,
          enabled: active,
          onSelected: onAskToRecord,
        ),
      if (session.supportsLocalRecording && mayRecordHere)
        _MenuEntry(
          icon: recordingHere ? MeetIcons.stopRecord : MeetIcons.record,
          label: recordingHere ? MeetingStrings.stopLocalRecording : MeetingStrings.recordHere,
          enabled: active || recordingHere,
          danger: !recordingHere,
          onSelected: onRecordHere,
        ),
    ];

    Future<void> meetingAction(Map<String, dynamic> action) => onError(() async {
      await session.meetingAction(action);
    });

    final media = [
      _DockButton(
        icon: session.microphoneEnabled ? MeetIcons.mic : MeetIcons.micOff,
        label: MeetingStrings.microphone,
        tone: session.microphoneEnabled ? _Tone.normal : _Tone.off,
        showLabel: labels,
        onPressed: canSend ? () => onError(() => session.setMicrophoneEnabled(!session.microphoneEnabled)) : null,
        options: () => _deviceMenu(RtcMediaDeviceKind.microphone),
        optionsEnabled: active,
        optionsTooltip: RtcSession.supportsSpeakerSelection
            ? MeetingStrings.chooseAudio
            : MeetingStrings.chooseMicrophone,
      ),
      _DockButton(
        icon: session.cameraEnabled ? MeetIcons.camera : MeetIcons.cameraOff,
        label: MeetingStrings.camera,
        tone: session.cameraEnabled ? _Tone.normal : _Tone.off,
        showLabel: labels,
        onPressed: canSend ? () => onError(() => session.setCameraEnabled(!session.cameraEnabled)) : null,
        options: () => _deviceMenu(RtcMediaDeviceKind.camera),
        optionsEnabled: active,
        optionsTooltip: MeetingStrings.chooseCamera,
      ),
      if (mobile)
        _DockButton(
          icon: MeetIcons.switchCamera,
          label: tr('Almaştiriş', 'Сменить', 'Switch'),
          tooltip: MeetingStrings.switchCamera,
          showLabel: labels,
          onPressed: canSend && session.cameraEnabled ? () => onError(session.switchCamera) : null,
        ),
      if (session.screenShareSupport != RtcScreenShareSupport.unsupported)
        _DockButton(
          icon: sharing ? MeetIcons.stopShare : MeetIcons.share,
          label: MeetingStrings.screen,
          tone: sharing ? _Tone.active : _Tone.normal,
          showLabel: labels,
          onPressed: active ? onShare : null,
        ),
    ];

    final collaboration = [
      if (session.supportsMeetingTools) ...[
        _DockButton(
          icon: MeetIcons.reaction,
          label: tr('Reaksiya', 'Реакция', 'Reaction'),
          showLabel: labels,
          menu: [
            for (final (value, label) in [
              ('thumbs_up', tr('👍  Ma’qullaş', '👍  Одобрить', '👍  Approve')),
              ('clap', tr('👏  Qarsak', '👏  Аплодисменты', '👏  Applause')),
              ('heart', tr('❤️  Rahmat', '❤️  Спасибо', '❤️  Thanks')),
              ('understood', tr('✅  Tuşundim', '✅  Понятно', '✅  Understood')),
              ('confused', tr('❓  Tuşunmadim', '❓  Непонятно', '❓  Confused')),
            ])
              _MenuEntry(
                label: label,
                onSelected: () => meetingAction(
                  value == 'understood' || value == 'confused'
                      ? {'type': 'feedback.set', 'value': value}
                      : {'type': 'reaction.send', 'reaction': value},
                ),
              ),
          ],
          onPressed: active ? () {} : null,
        ),
        _DockButton(
          icon: MeetIcons.hand,
          label: handUp
              ? tr('Qölni tuşiriş', 'Опустить руку', 'Lower hand')
              : tr('Qöl kötariş', 'Поднять руку', 'Raise hand'),
          tone: handUp ? _Tone.active : _Tone.normal,
          showLabel: labels,
          onPressed: active ? () => meetingAction({'type': 'hand.set', 'raised': !handUp}) : null,
        ),
        _DockButton(
          icon: MeetIcons.board,
          label: tr('Doska', 'Доска', 'Board'),
          showLabel: labels,
          onPressed: active ? () => meetingAction({'type': 'board.open'}) : null,
        ),
      ],
      if (hostTools.isNotEmpty)
        _DockButton(
          icon: MeetIcons.more,
          label: tr('Yana', 'Ещё', 'More'),
          showLabel: labels,
          dot: recordingOn || recordingHere ? c.danger : (captionsOn ? c.accent : null),
          menu: hostTools,
          onPressed: active ? () {} : null,
        ),
    ];

    final leave = _DockButton(
      icon: MeetIcons.leave,
      label: MeetingStrings.leave,
      tone: _Tone.danger,
      wide: true,
      showLabel: labels,
      onPressed: session.isActive ? () => onError(session.leave) : null,
      menu: session.isHost
          ? [
              _MenuEntry(icon: MeetIcons.leave, label: MeetingStrings.leave, onSelected: () => onError(session.leave)),
              _MenuEntry(
                icon: MeetIcons.ended,
                label: MeetingStrings.endForAll,
                danger: true,
                enabled: active,
                onSelected: () => onError(session.endMeeting),
              ),
            ]
          : null,
    );

    final divider = Container(
      width: 1,
      height: 28,
      margin: EdgeInsets.only(bottom: labels ? 18 : 0),
      color: c.divider,
    );

    return Container(
      width: double.infinity,
      color: c.background,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: labels ? 6 : 10,
        runSpacing: 10,
        children: [
          ...media,
          if (collaboration.isNotEmpty && labels) divider,
          ...collaboration,
          if (labels) divider,
          leave,
        ],
      ),
    );
  }
}

/// [devices] with one entry per name. macOS lists the system default device
/// a second time under its own id (and a Bluetooth headset may appear more
/// than once), so the same name would repeat in the menu. Of a repeated name
/// the entry [current] points at stays, else the first (the default). Devices
/// without a name (browsers before permission) are all kept.
List<RtcMediaDevice> distinctDevices(List<RtcMediaDevice> devices, String? current) {
  final chosen = <String, RtcMediaDevice>{};
  for (final d in devices) {
    if (d.label.isEmpty) continue;
    final key = '${d.kind.name}:${d.label}';
    final kept = chosen[key];
    if (kept == null || (d.id == current && kept.id != current)) chosen[key] = d;
  }
  return [
    for (final d in devices)
      if (d.label.isEmpty || identical(chosen['${d.kind.name}:${d.label}'], d)) d,
  ];
}

extension on _Controls {
  /// Microphones (and, where the platform allows, speakers) or cameras, the
  /// ones in use checked. Loaded when the arrow is tapped, so plugged-in
  /// devices show up without a listener.
  Future<List<_MenuEntry>> _deviceMenu(RtcMediaDeviceKind kind) async {
    final camera = kind == RtcMediaDeviceKind.camera;
    final speakers = !camera && RtcSession.supportsSpeakerSelection;
    final List<RtcMediaDevice> all;
    try {
      all = await RtcSession.listMediaDevices();
    } catch (_) {
      return [_MenuEntry(label: MeetingStrings.noDevices, enabled: false, onSelected: () {})];
    }
    final inputs = all.where((d) => d.kind == kind).toList();
    final outputs = speakers
        ? all.where((d) => d.kind == RtcMediaDeviceKind.speaker).toList()
        : const <RtcMediaDevice>[];

    List<_MenuEntry> section(
      List<RtcMediaDevice> devices,
      String? current,
      String fallbackName,
      Future<void> Function(String id) select,
    ) {
      devices = distinctDevices(devices, current);
      if (devices.isEmpty) return [_MenuEntry(label: MeetingStrings.noDevices, enabled: false, onSelected: () {})];
      // Without a known id the platform default (listed first) is in use.
      final selectedId = devices.any((d) => d.id == current) ? current : devices.first.id;
      return [
        for (final (i, d) in devices.indexed)
          _MenuEntry(
            label: _deviceName(d) ?? '$fallbackName ${i + 1}',
            selected: d.id == selectedId,
            onSelected: () => onError(() => select(d.id)),
          ),
      ];
    }

    final inputEntries = section(
      inputs,
      camera ? session.cameraDeviceId : session.microphoneDeviceId,
      camera ? MeetingStrings.camera : MeetingStrings.microphone,
      camera ? session.selectCamera : session.selectMicrophone,
    );
    // Browsers without setSinkId (Safari) list no speakers.
    if (!speakers || outputs.isEmpty) return inputEntries;
    return [
      _MenuEntry.header(MeetingStrings.microphone),
      ...inputEntries,
      _MenuEntry.header(MeetingStrings.speaker),
      ...section(
        outputs,
        // Phones start on the loudspeaker.
        session.speakerDeviceId ??
            outputs.where((d) => d.id == 'speaker' || d.id == 'Speaker').map((d) => d.id).firstOrNull,
        MeetingStrings.speaker,
        session.selectSpeaker,
      ),
    ];
  }

  /// Readable names for the fixed phone outputs; the platform's label
  /// otherwise, `null` when it has none.
  static String? _deviceName(RtcMediaDevice d) {
    if (d.kind == RtcMediaDeviceKind.speaker) {
      switch (d.id) {
        case 'speaker' || 'Speaker':
          return MeetingStrings.loudspeaker;
        case 'earpiece':
          return MeetingStrings.earpiece;
        case 'wired-headset':
          return MeetingStrings.headphones;
      }
    }
    return d.label.isNotEmpty ? d.label : null;
  }
}

class _MenuEntry {
  const _MenuEntry({
    required this.label,
    required this.onSelected,
    this.icon,
    this.danger = false,
    this.enabled = true,
    this.selected = false,
  }) : header = false;

  /// A section title: not selectable, with a divider above all but the first.
  const _MenuEntry.header(this.label)
    : onSelected = _noop,
      icon = null,
      danger = false,
      enabled = false,
      selected = false,
      header = true;

  static void _noop() {}

  final String label;
  final IconData? icon;
  final bool danger;
  final bool enabled;

  /// Marks the current choice with a check.
  final bool selected;
  final bool header;
  final VoidCallback onSelected;
}

/// Round dock button (pill for leave), optional label below and an optional
/// menu that opens above it.
class _DockButton extends StatefulWidget {
  const _DockButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tone = _Tone.normal,
    this.showLabel = false,
    this.wide = false,
    this.menu,
    this.dot,
    this.tooltip,
    this.options,
    this.optionsTooltip,
    this.optionsEnabled = true,
  });

  final IconData icon;
  final String label;

  /// Longer text for the tooltip and screen readers; defaults to [label].
  final String? tooltip;
  final VoidCallback? onPressed;
  final _Tone tone;
  final bool showLabel;
  final bool wide;
  final List<_MenuEntry>? menu;
  final Color? dot;

  /// Shows a small arrow beside the button that opens these entries (device
  /// choice). `null` hides the arrow.
  final Future<List<_MenuEntry>> Function()? options;
  final String? optionsTooltip;
  final bool optionsEnabled;

  @override
  State<_DockButton> createState() => _DockButtonState();
}

class _DockButtonState extends State<_DockButton> {
  bool _hover = false;
  bool _arrowHover = false;
  bool _loadingOptions = false;

  Future<void> _openMenu() => _showMenu(widget.menu!);

  Future<void> _openOptions() async {
    if (_loadingOptions) return;
    setState(() => _loadingOptions = true);
    try {
      final entries = await widget.options!();
      if (mounted) await _showMenu(entries);
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  Future<void> _showMenu(List<_MenuEntry> entries) async {
    final c = MeetColors.of(context);
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final rect = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    final chosen = await showMenu<int>(
      context: context,
      // Open above the dock, left-aligned with the button.
      position: RelativeRect.fromLTRB(rect.left, rect.top - 8, overlay.size.width - rect.right, rect.top),
      popUpAnimationStyle: const AnimationStyle(duration: Duration(milliseconds: 150)),
      items: [
        for (final (i, e) in entries.indexed)
          if (e.header) ...[
            if (i > 0) const PopupMenuDivider(),
            PopupMenuItem<int>(
              enabled: false,
              height: 30,
              child: Text(e.label.toUpperCase(), style: MeetText(c).micro.copyWith(color: c.textSecondary)),
            ),
          ] else
            PopupMenuItem<int>(
              value: i,
              enabled: e.enabled,
              height: 40,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e.icon != null) ...[
                    Icon(e.icon, size: 18, color: e.danger ? c.danger : c.textSecondary),
                    const SizedBox(width: 12),
                  ],
                  Flexible(
                    child: Text(
                      e.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MeetText(c).body.copyWith(
                        color: e.danger ? c.danger : null,
                        fontWeight: e.selected ? FontWeight.w600 : null,
                      ),
                    ),
                  ),
                  if (e.selected) ...[const SizedBox(width: 12), Icon(MeetIcons.check, size: 16, color: c.accent)],
                ],
              ),
            ),
      ],
    );
    if (chosen != null) entries[chosen].onSelected();
  }

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final enabled = widget.onPressed != null;
    final (Color bg, Color fg) = switch (widget.tone) {
      _Tone.normal => (_hover ? Color.alphaBlend(c.hover, c.surfaceAlt) : c.surfaceAlt, c.textPrimary),
      _Tone.off => (c.danger.withValues(alpha: _hover ? .26 : .18), c.danger),
      _Tone.active => (c.accent, c.onAccent),
      _Tone.danger => (_hover ? Color.alphaBlend(Colors.black26, c.danger) : c.danger, c.onDanger),
    };
    final shape = widget.wide ? const StadiumBorder() : const CircleBorder() as OutlinedBorder;
    final button = Semantics(
      button: true,
      label: widget.tooltip ?? widget.label,
      enabled: enabled,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: !enabled ? null : (widget.menu != null ? _openMenu : widget.onPressed),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: enabled ? 1 : .4,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: widget.wide ? 68 : 48,
              height: 48,
              decoration: ShapeDecoration(color: bg, shape: shape),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(widget.icon, size: 20, color: fg),
                  if (widget.dot != null)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: widget.dot,
                          shape: BoxShape.circle,
                          border: Border.all(color: bg, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final hasArrow = widget.options != null;
    final optionsEnabled = hasArrow && widget.optionsEnabled && !_loadingOptions;
    final tipped = Tooltip(message: widget.tooltip ?? widget.label, child: button);
    // The button and its arrow share one capsule, so the arrow reads as part
    // of the button rather than a loose piece beside it.
    final withArrow = !hasArrow
        ? tipped
        : DecoratedBox(
            decoration: ShapeDecoration(color: c.surface, shape: const StadiumBorder()),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                tipped,
                Tooltip(
                  message: widget.optionsTooltip ?? widget.label,
                  child: Semantics(
                    button: true,
                    label: widget.optionsTooltip ?? widget.label,
                    enabled: optionsEnabled,
                    child: MouseRegion(
                      cursor: optionsEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
                      onEnter: (_) => setState(() => _arrowHover = true),
                      onExit: (_) => setState(() => _arrowHover = false),
                      child: GestureDetector(
                        onTap: optionsEnabled ? _openOptions : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 30,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _arrowHover && optionsEnabled ? c.hover : Colors.transparent,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(24)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              MeetIcons.devices,
                              size: 16,
                              color: c.textSecondary.withValues(alpha: optionsEnabled ? 1 : .4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
    final labelled = widget.showLabel
        ? SizedBox(
            width: hasArrow ? 96 : 76,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                withArrow,
                const SizedBox(height: 5),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: MeetText(c).caption.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          )
        : withArrow;
    return labelled;
  }
}
