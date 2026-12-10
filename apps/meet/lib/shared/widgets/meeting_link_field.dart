import 'dart:async';

import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/data/platform/join_platform.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Field for a pasted meeting link; opens its join page.
class MeetingLinkField extends ConsumerStatefulWidget {
  const MeetingLinkField({super.key});

  @override
  ConsumerState<MeetingLinkField> createState() => _MeetingLinkFieldState();
}

class _MeetingLinkFieldState extends ConsumerState<MeetingLinkField> {
  final _link = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _open() {
    final text = _link.text.trim();
    final link = MeetingLink.tryParse(text);
    if (link == null) {
      final insecure = text.toLowerCase().startsWith('http://');
      setState(() => _error = insecure ? context.t.join.linkInsecure : context.t.join.linkInvalid);
      return;
    }
    setState(() => _error = null);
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
  Widget build(BuildContext context) => Row(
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
            errorText: _error,
            errorMaxLines: 2,
          ),
          onSubmitted: (_) => _open(),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      FilledButton(key: const Key('link.open'), onPressed: _open, child: Text(context.t.join.openLink)),
    ],
  );
}
