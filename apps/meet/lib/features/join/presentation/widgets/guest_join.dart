import 'dart:async';

import 'package:ecochain_meet_app/shared/meeting_languages.dart';
import 'package:ecochain_meet_app/core/logging/app_logger.dart';
import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/presentation/join_link_controller.dart';
import 'package:ecochain_meet_app/features/join/presentation/join_messages.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/device_picker.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_notice.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_preview.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_scaffold.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_meet_app/storage/join_prefs.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Camera preview, name and devices before joining, or the meeting while the
/// call is active. The choices are remembered for the next meeting.
class GuestJoin extends ConsumerStatefulWidget {
  const GuestJoin({super.key, required this.link});

  final MeetingLink link;

  @override
  ConsumerState<GuestJoin> createState() => _GuestJoinState();
}

class _GuestJoinState extends ConsumerState<GuestJoin> {
  /// When `rate_limited` comes without `Retry-After`.
  static const _defaultWait = Duration(seconds: 10);

  /// From this width the preview and the form stand side by side.
  static const _twoColumns = 760.0;

  final _name = TextEditingController();
  final _preview = RtcDevicePreview();
  late bool _microphone;
  late bool _camera;
  String? _microphoneId;
  String? _cameraId;
  String? _speakerId;
  List<RtcMediaDevice> _devices = const [];
  bool _nameMissing = false;

  Timer? _countdown;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(joinPrefsProvider);
    _name.text = prefs.guestName ?? '';
    _microphone = prefs.microphone;
    _camera = prefs.camera;
    _microphoneId = prefs.microphoneId;
    _cameraId = prefs.cameraId;
    _speakerId = prefs.speakerId;
    _name.addListener(() => setState(() {}));
    unawaited(_start());
  }

  /// Names of devices come only after a permission, so they are listed after
  /// the camera opens.
  Future<void> _start() async {
    if (_camera) await _preview.show(deviceId: _cameraId);
    await _listDevices();
  }

  Future<void> _listDevices() async {
    try {
      final devices = await RtcSession.listMediaDevices();
      if (mounted) setState(() => _devices = devices);
      // The plugin throws strings, not only exceptions.
    } catch (e, st) {
      logger.warning('join: cannot list devices', e, st);
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _name.dispose();
    _preview.dispose();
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

  JoinPrefs get _prefs => ref.read(joinPrefsProvider.notifier);

  void _setMicrophone(bool on) {
    setState(() => _microphone = on);
    _prefs.setMicrophone(on);
  }

  void _setCamera(bool on) {
    setState(() => _camera = on);
    _prefs.setCamera(on);
    unawaited(on ? _preview.show(deviceId: _cameraId) : _preview.hide());
  }

  void _pick(RtcMediaDeviceKind kind, String? id) {
    setState(() {
      switch (kind) {
        case RtcMediaDeviceKind.microphone:
          _microphoneId = id;
          _prefs.setMicrophoneId(id);
        case RtcMediaDeviceKind.camera:
          _cameraId = id;
          _prefs.setCameraId(id);
          if (_camera) unawaited(_preview.show(deviceId: id));
        case RtcMediaDeviceKind.speaker:
          _speakerId = id;
          _prefs.setSpeakerId(id);
      }
    });
  }

  /// A saved device that is gone falls back to the default.
  String? _present(RtcMediaDeviceKind kind, String? id) =>
      _devices.any((d) => d.kind == kind && d.id == id) ? id : null;

  Future<void> _join() async {
    final staff = ref.read(staffJoinProvider(widget.link.server)) != null;
    final name = _name.text.trim();
    setState(() => _nameMissing = !staff && name.isEmpty);
    if (_nameMissing) return;
    if (!staff) _prefs.setGuestName(name);
    // Phones open one camera at a time: the call needs it.
    await _preview.hide();
    if (!mounted) return;
    await ref
        .read(joinLinkControllerProvider(widget.link).notifier)
        .join(
          name: staff ? null : name,
          microphone: _microphone,
          camera: _camera,
          microphoneId: _present(RtcMediaDeviceKind.microphone, _microphoneId),
          cameraId: _present(RtcMediaDeviceKind.camera, _cameraId),
          speakerId: _present(RtcMediaDeviceKind.speaker, _speakerId),
        );
    // Joining failed: the preview comes back.
    if (mounted && !ref.read(meetingServiceProvider).session.isActive && _camera) {
      await _preview.show(deviceId: _cameraId);
    }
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
    final home = ref.watch(homeServerProvider);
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
        final preview = JoinPreview(
          preview: _preview,
          cameraOn: _camera,
          name: staffName ?? _name.text.trim(),
        );
        final form = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.link.server != home) ...[
              JoinNotice(key: const Key('join.server'), t.join.subtitle(server: widget.link.server.authority)),
              const SizedBox(height: AppSpacing.md),
            ],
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
                onSubmitted: waiting ? null : (_) => unawaited(_join()),
              ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              key: const Key('join.microphone'),
              contentPadding: EdgeInsets.zero,
              title: Text(t.join.microphone),
              secondary: Icon(_microphone ? MeetIcons.mic : MeetIcons.micOff),
              value: _microphone,
              onChanged: busy ? null : _setMicrophone,
            ),
            SwitchListTile(
              key: const Key('join.camera'),
              contentPadding: EdgeInsets.zero,
              title: Text(t.join.camera),
              secondary: Icon(_camera ? MeetIcons.camera : MeetIcons.cameraOff),
              value: _camera,
              onChanged: busy ? null : _setCamera,
            ),
            if (_devices.isNotEmpty)
              _Devices(
                devices: _devices,
                microphoneId: _microphoneId,
                cameraId: _cameraId,
                speakerId: _speakerId,
                onPick: busy ? null : _pick,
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
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: busy || waiting ? null : () => unawaited(_join()),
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
        return JoinScaffold(
          maxWidth: 960,
          children: [
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth >= _twoColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: preview),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(flex: 2, child: form),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        preview,
                        const SizedBox(height: AppSpacing.lg),
                        form,
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// Microphone, camera and speaker pickers, folded: most people keep the
/// defaults.
class _Devices extends StatelessWidget {
  const _Devices({
    required this.devices,
    required this.microphoneId,
    required this.cameraId,
    required this.speakerId,
    required this.onPick,
  });

  final List<RtcMediaDevice> devices;
  final String? microphoneId;
  final String? cameraId;
  final String? speakerId;
  final void Function(RtcMediaDeviceKind kind, String? id)? onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final onPick = this.onPick;
    Widget picker(RtcMediaDeviceKind kind, String? selected, String label, IconData icon) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: DevicePicker(
        devices: [
          for (final d in devices)
            if (d.kind == kind) d,
        ],
        selected: selected,
        label: label,
        icon: icon,
        onChanged: onPick == null ? null : (id) => onPick(kind, id),
      ),
    );
    final speakers = devices.any((d) => d.kind == RtcMediaDeviceKind.speaker) && RtcSession.supportsSpeakerSelection;
    return ExpansionTile(
      key: const Key('join.devices'),
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(top: AppSpacing.xs),
      leading: const Icon(Icons.tune_rounded),
      title: Text(t.join.devices),
      children: [
        picker(RtcMediaDeviceKind.microphone, microphoneId, t.join.microphone, MeetIcons.mic),
        picker(RtcMediaDeviceKind.camera, cameraId, t.join.camera, MeetIcons.camera),
        if (speakers) picker(RtcMediaDeviceKind.speaker, speakerId, t.join.speaker, Icons.volume_up_rounded),
      ],
    );
  }
}
