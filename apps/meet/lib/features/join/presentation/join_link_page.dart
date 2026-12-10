import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/confirm_server.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/guest_join.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_notice.dart';
import 'package:ecochain_meet_app/features/join/presentation/widgets/join_scaffold.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A meeting link: `/j/<code>` of the home server, or
/// `/j/<code>?server=<host[:port]>` of another one.
class JoinLinkPage extends ConsumerWidget {
  const JoinLinkPage({super.key, required this.code, this.server});

  static const path = '/j/:code';
  static const name = 'joinLink';

  final String code;
  final String? server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = MeetingLink.fromRoute(code: code, server: server, home: ref.watch(homeServerProvider));
    if (link == null) {
      return JoinScaffold(children: [JoinNotice(context.t.join.errors.linkNotFound, isError: true)]);
    }
    if (!ref.watch(isKnownServerProvider(link.server))) return ConfirmServer(link: link);
    return GuestJoin(key: ValueKey(link), link: link);
  }
}
