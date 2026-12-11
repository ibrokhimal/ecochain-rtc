import 'package:ecochain_meet_app/config/env.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meet_app/storage/known_servers.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'join_servers.g.dart';

/// Server of a `/j/:code` route that names no other: on the web the one the
/// page was loaded from, in native apps the default SaaS address.
@riverpod
MeetServer? homeServer(Ref ref) => MeetServer.fromConfig(
  kIsWeb ? Uri.base : Uri.parse(Env.apiBaseUrl),
  allowInsecureLocalhost: Env.allowInsecureLocalhost,
);

/// Whether requests may be sent to [server] without asking the user.
@riverpod
bool isKnownServer(Ref ref, MeetServer server) =>
    server == ref.watch(homeServerProvider) || ref.watch(knownServersProvider).authorities.contains(server.authority);

/// The name a signed-in staff member joins [server] with, or `null` when they
/// join it as a guest (signed out, or not the home server). Empty when the
/// login system sent no name.
@riverpod
String? staffJoin(Ref ref, MeetServer server) {
  if (server != ref.watch(homeServerProvider)) return null;
  return switch (ref.watch(authStatusProvider)) {
    SignedIn(:final displayName) => displayName ?? '',
    _ => null,
  };
}
