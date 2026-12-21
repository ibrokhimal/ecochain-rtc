import 'dart:async';

import 'package:ecochain_meet_app/core/lifecycle/app_lifecycle.dart';
import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/data/platform/join_platform.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Field for a meeting link, or only its code on the home server; opens its
/// join page. On desktop a link already copied is offered with one click.
class MeetingLinkField extends ConsumerStatefulWidget {
  const MeetingLinkField({super.key});

  @override
  ConsumerState<MeetingLinkField> createState() => _MeetingLinkFieldState();
}

class _MeetingLinkFieldState extends ConsumerState<MeetingLinkField> {
  final _link = TextEditingController();
  String? _error;

  /// A meeting link found on the clipboard, offered as a chip.
  MeetingLink? _copied;

  /// Phones show a paste banner for every read, so only desktops look.
  static bool get _readsClipboard =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  @override
  void initState() {
    super.initState();
    unawaited(_checkClipboard());
  }

  Future<void> _checkClipboard() async {
    if (!_readsClipboard) return;
    final String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on PlatformException {
      return;
    }
    if (!mounted) return;
    final link = text == null ? null : MeetingLink.tryParse(text);
    if (link != _copied) setState(() => _copied = link);
  }

  /// A whole link, or a bare code of the home server.
  MeetingLink? _parse(String text) =>
      MeetingLink.tryParse(text) ?? MeetingLink.fromRoute(code: text, server: null, home: ref.read(homeServerProvider));

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _open() {
    final text = _link.text.trim();
    final link = _parse(text);
    if (link == null) {
      final insecure = text.toLowerCase().startsWith('http://');
      setState(() => _error = insecure ? context.t.join.linkInsecure : context.t.join.linkInvalid);
      return;
    }
    setState(() => _error = null);
    _go(link);
  }

  void _go(MeetingLink link) {
    final home = ref.read(homeServerProvider);
    if (kIsWeb && link.server != home) {
      unawaited(_leaveFor(link));
      return;
    }
    // Not push: the page below would show the same active call a second time.
    context.go(link.location(home: home));
  }

  /// Web: hands over to the page of the other server. The link does not become
  /// a route here: a reload would send its code to the server of this page.
  Future<void> _leaveFor(MeetingLink link) async {
    final t = context.t;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.join.unknownServer(server: link.server.authority)),
        content: Text(t.join.unknownServerHint),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.common.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(t.join.connect)),
        ],
      ),
    );
    if (confirmed == true) openPage(link.uri);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appLifecycleProvider, (_, state) {
      if (state == AppLifecycleState.resumed) unawaited(_checkClipboard());
    });
    final copied = _copied;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(context),
        if (copied != null) ...[
          const SizedBox(height: AppSpacing.sm),
          ActionChip(
            key: const Key('link.copied'),
            avatar: const Icon(Icons.content_paste_go_rounded, size: 18),
            label: Text(
              context.t.join.copiedLink(link: '${copied.server.authority}/j/${copied.code.substring(0, 6)}…'),
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: () => _go(copied),
          ),
        ],
      ],
    );
  }

  Widget _field(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: TextField(
          key: const Key('link.field'),
          controller: _link,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: context.t.join.link,
            hintText: 'https://…/j/…',
            prefixIcon: const Icon(Icons.link_rounded),
            errorText: _error,
            errorMaxLines: 2,
          ),
          onSubmitted: (_) => _open(),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      FilledButton(
        key: const Key('link.open'),
        style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
        onPressed: _open,
        child: Text(context.t.join.openLink),
      ),
    ],
  );
}
