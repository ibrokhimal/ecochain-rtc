import 'dart:async';

import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';

import 'dev_token.dart';
import 'meet_design.dart';
import 'strings.dart';

/// What is needed to join: values entered in [JoinPanel], or the answer of a
/// backend.
class JoinRequest {
  /// Creates a request.
  const JoinRequest({
    required this.url,
    required this.token,
    required this.microphone,
    required this.camera,
    this.tokenProvider,
  });

  /// Signaling URL.
  final Uri url;

  /// Room token.
  final String token;

  /// Start with the microphone on.
  final bool microphone;

  /// Start with the camera on.
  final bool camera;

  /// Fetches a fresh token for the same room and identity, see
  /// [RtcConnectOptions.tokenProvider]. [JoinPanel] leaves it `null`.
  final Future<String> Function()? tokenProvider;
}

/// Form for joining a meeting with a server URL and token.
///
/// In development the "get development token" button fills the token from
/// the server's `/v1/dev/token` endpoint using [room], [identity] and
/// [displayName]. Real apps hide the form and pass a backend token straight
/// to [RtcSession.connect].
///
/// [onJoin] is called with the entered values; it should call
/// [RtcSession.connect] and may throw [RtcException], which is shown inline.
class JoinPanel extends StatefulWidget {
  /// Creates the panel.
  const JoinPanel({
    super.key,
    required this.onJoin,
    this.initialUrl = 'ws://127.0.0.1:7880/v1/rtc',
    this.room = 'demo',
    this.identity = 'user',
    this.displayName,
    this.title = 'Ecochain Meet',
    this.lastEndReason,
    this.initialMicrophone = true,
    this.initialCamera = true,
    this.autoJoin = false,
  });

  /// Called when the user taps join.
  final Future<void> Function(JoinRequest request) onJoin;

  /// Prefilled server URL.
  final String initialUrl;

  /// Room for development tokens.
  final String room;

  /// Identity for development tokens.
  final String identity;

  /// Display name for development tokens.
  final String? displayName;

  /// Heading.
  final String title;

  /// Reason of the previous session's end, shown as a notice.
  final RtcDisconnectReason? lastEndReason;

  /// Initial microphone switch position.
  final bool initialMicrophone;

  /// Initial camera switch position.
  final bool initialCamera;

  /// Development aid: fetch a development token and join right after the
  /// panel appears (used for unattended two-device tests).
  final bool autoJoin;

  @override
  State<JoinPanel> createState() => _JoinPanelState();
}

class _JoinPanelState extends State<JoinPanel> {
  late final _url = TextEditingController(text: widget.initialUrl);
  late final _room = TextEditingController(text: widget.room);
  late final _identity = TextEditingController(text: widget.identity);
  late final _name = TextEditingController(text: widget.displayName ?? widget.identity);
  final _token = TextEditingController();
  late bool _microphone = widget.initialMicrophone;
  late bool _camera = widget.initialCamera;
  bool _host = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.autoJoin && widget.lastEndReason == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_join()));
    }
  }

  @override
  void dispose() {
    for (final c in [_url, _room, _identity, _name, _token]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchToken() async {
    setState(() => _error = null);
    try {
      final token = await fetchDevToken(
        Uri.parse(_url.text.trim()),
        room: _room.text.trim(),
        identity: _identity.text.trim(),
        name: _name.text.trim(),
        host: _host,
      );
      if (mounted) setState(() => _token.text = token);
    } catch (e) {
      if (mounted) {
        setState(() => _error = tr('Token olinmadi: $e', 'Токен не получен: $e', 'Could not get a token: $e'));
      }
    }
  }

  Future<void> _join() async {
    if (_busy) return; // a second tap must not start a second call
    if (_token.text.trim().isEmpty) await _fetchToken();
    if (!mounted || _token.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_microphone || _camera) {
        await RtcSession.requestPermissions(microphone: _microphone, camera: _camera);
      }
      await widget.onJoin(
        JoinRequest(
          url: Uri.parse(_url.text.trim()),
          token: _token.text.trim(),
          microphone: _microphone,
          camera: _camera,
        ),
      );
    } on RtcException catch (e) {
      if (mounted) setState(() => _error = MeetingStrings.error(e.code));
    } on FormatException {
      if (mounted) setState(() => _error = MeetingStrings.error(RtcErrorCode.invalidUrl));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: MeetingStrings.languageListenable,
    builder: (context, _, _) => _build(context),
  );
  Widget _build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    return ColoredBox(
      color: c.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              padding: MediaQuery.sizeOf(context).width < 480
                  ? const EdgeInsets.fromLTRB(18, 22, 18, 18)
                  : const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(MeetShapes.lg),
                border: Border.all(color: c.border),
                boxShadow: [BoxShadow(color: c.shadow, blurRadius: 12, offset: const Offset(0, 2))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color.lerp(c.accent, Colors.white, .15)!, c.accent],
                          ),
                          borderRadius: BorderRadius.circular(MeetShapes.md),
                        ),
                        child: Icon(MeetIcons.camera, color: c.onAccent, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.title, style: text.headline),
                            const SizedBox(height: 2),
                            Text(
                              tr(
                                'Qo‘shilishdan oldin qurilmalarni tanlang',
                                'Выберите устройства перед входом',
                                'Choose your devices before joining',
                              ),
                              style: text.secondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (widget.lastEndReason != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(MeetShapes.md),
                      ),
                      child: Row(
                        children: [
                          Icon(MeetIcons.info, size: 18, color: c.accent),
                          const SizedBox(width: 10),
                          Expanded(child: Text(MeetingStrings.reason(widget.lastEndReason), style: text.body)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: _DeviceToggle(
                          on: _microphone,
                          icon: _microphone ? MeetIcons.mic : MeetIcons.micOff,
                          label: MeetingStrings.microphone,
                          onChanged: (v) => setState(() => _microphone = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DeviceToggle(
                          on: _camera,
                          icon: _camera ? MeetIcons.camera : MeetIcons.cameraOff,
                          label: MeetingStrings.camera,
                          onChanged: (v) => setState(() => _camera = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    tr('ULANISH', 'ПОДКЛЮЧЕНИЕ', 'CONNECTION'),
                    style: text.micro.copyWith(color: c.textTertiary, letterSpacing: .8),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _url,
                    decoration: InputDecoration(
                      labelText: MeetingStrings.serverUrl,
                      hintText: 'wss://…/v1/rtc',
                      prefixIcon: Icon(MeetIcons.server, size: 18),
                    ),
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _room,
                          decoration: InputDecoration(labelText: MeetingStrings.room),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _identity,
                          decoration: const InputDecoration(labelText: 'ID'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _name,
                          decoration: InputDecoration(labelText: MeetingStrings.name),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _token,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: MeetingStrings.token,
                      prefixIcon: const Icon(MeetIcons.key, size: 18),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(MeetShapes.sm),
                        onTap: () => setState(() => _host = !_host),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(top: 4, bottom: 4, end: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(value: _host, onChanged: (v) => setState(() => _host = v ?? false)),
                              Text(MeetingStrings.host, style: text.body),
                            ],
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _busy ? null : () => unawaited(_fetchToken()),
                        icon: const Icon(MeetIcons.key, size: 16),
                        label: Text(MeetingStrings.devToken),
                      ),
                    ],
                  ),
                  if (_error case final error?)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: c.danger.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(MeetShapes.md),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(MeetIcons.warning, size: 18, color: c.danger),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(error, style: text.body.copyWith(color: c.danger)),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: _busy ? null : () => unawaited(_join()),
                    icon: _busy
                        ? SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent),
                          )
                        : const Icon(MeetIcons.join, size: 18),
                    label: Text(MeetingStrings.join),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Microphone / camera choice before joining: a tappable tile with a switch.
class _DeviceToggle extends StatelessWidget {
  const _DeviceToggle({required this.on, required this.icon, required this.label, required this.onChanged});

  final bool on;
  final IconData icon;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = MeetColors.of(context);
    final text = MeetText(c);
    return Material(
      color: on ? c.accentSoft : c.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MeetShapes.md),
        side: BorderSide(color: on ? c.accent.withValues(alpha: .35) : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onChanged(!on),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: on ? c.accent : c.danger.withValues(alpha: .14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: on ? c.onAccent : c.danger),
                  ),
                  const Spacer(),
                  Transform.scale(
                    scale: .8,
                    child: Switch(value: on, onChanged: onChanged),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodyStrong),
              Text(on ? 'Yoqilgan' : tr('O‘chirilgan', 'Выключено', 'Off'), style: text.caption),
            ],
          ),
        ),
      ),
    );
  }
}
