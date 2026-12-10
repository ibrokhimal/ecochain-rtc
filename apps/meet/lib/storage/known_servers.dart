import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';

part 'known_servers.storage.dart';
part 'known_servers.g.dart';

/// Meet servers the user agreed to connect to.
@LocalStorage('known_servers')
class _KnownServers {
  /// `host` or `host:port`, see `MeetServer.authority`.
  List<String> authorities = [];
}
