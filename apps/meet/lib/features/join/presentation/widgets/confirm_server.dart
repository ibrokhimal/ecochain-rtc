import 'package:ecochain_meet_app/core/extensions/context_x.dart';
import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/data/platform/join_platform.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_scaffold.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/routes.dart';
import 'package:ecochain_meet_app/storage/known_servers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Asks before the first request to a server the user has not used yet.
class ConfirmServer extends ConsumerWidget {
  const ConfirmServer({super.key, required this.link});

  final MeetingLink link;

  void _confirm(WidgetRef ref) {
    // A browser page may only call its own server, so the web app hands over
    // to the page of the other one.
    if (kIsWeb) return openPage(link.uri);
    final known = ref.read(knownServersProvider).authorities;
    ref.read(knownServersProvider.notifier).setAuthorities([...known, link.server.authority]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => JoinScaffold(
    children: [
      Text(context.t.join.unknownServer(server: link.server.authority), style: context.textTheme.titleLarge),
      const SizedBox(height: AppSpacing.sm),
      Text(context.t.join.unknownServerHint),
      const SizedBox(height: AppSpacing.lg),
      FilledButton(
        key: const Key('server.confirm'),
        onPressed: () => _confirm(ref),
        child: Text(context.t.join.connect),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextButton(
        key: const Key('server.decline'),
        onPressed: () => context.go(AppRoutes.initial),
        child: Text(context.t.common.cancel),
      ),
    ],
  );
}
