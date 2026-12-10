import 'package:flutter/foundation.dart';

/// A Meet backend: the domain of a meeting link.
@immutable
class MeetServer {
  const MeetServer._(this.origin);

  /// Parses `host` or `host:port`. The server is always reached over https.
  ///
  /// Only plain ASCII DNS names and dotted IPv4 addresses are accepted, so the
  /// name shown to the user is exactly the one that is contacted.
  static MeetServer? tryParse(String authority) {
    final match = _authority.firstMatch(authority);
    if (match == null) return null;
    final host = match[1]!.toLowerCase();
    final port = match[2] == null ? 443 : int.parse(match[2]!);
    if (host.length > 253 || port < 1 || port > 65535) return null;
    final labels = host.split('.');
    // Forms like `2130706433` or `0x7f.1` are addresses in disguise.
    if (_number.hasMatch(labels.last) && !_isIPv4(labels)) return null;
    return MeetServer._(Uri(scheme: 'https', host: host, port: port));
  }

  /// The server of a URL this build or the browser already trusts
  /// (`API_BASE_URL`, the address of the web page); everything after the
  /// authority is ignored. Plain http is for loopback development only.
  static MeetServer? fromConfig(Uri url, {required bool allowInsecureLocalhost}) {
    if (url.isScheme('https')) return tryParse(url.authority);
    final loopback = url.host == 'localhost' || url.host == '127.0.0.1';
    if (!url.isScheme('http') || !loopback || !allowInsecureLocalhost) return null;
    return MeetServer._(Uri(scheme: 'http', host: url.host, port: url.port));
  }

  static final _authority = RegExp(
    r'^([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*)(?::([0-9]{1,5}))?$',
    caseSensitive: false,
  );
  static final _number = RegExp(r'^(?:[0-9]+|0x[0-9a-f]*)$');
  static final _octet = RegExp(r'^(?:0|[1-9][0-9]{0,2})$');

  static bool _isIPv4(List<String> labels) =>
      labels.length == 4 && labels.every((l) => _octet.hasMatch(l) && int.parse(l) <= 255);

  /// Scheme, host and port without a path.
  final Uri origin;

  /// `host` or `host:port`: what the user sees and confirms.
  String get authority => origin.authority;

  @override
  bool operator ==(Object other) => other is MeetServer && other.origin == origin;

  @override
  int get hashCode => origin.hashCode;
}

/// `https://<server>/j/<code>`. The code is opaque to the app.
@immutable
class MeetingLink {
  const MeetingLink._(this.server, this.code);

  /// Parses a link pasted by the user. Anything but the exact format is
  /// rejected: no other scheme, user info, query or fragment.
  static MeetingLink? tryParse(String input) {
    final match = _link.firstMatch(input.trim());
    if (match == null) return null;
    return _create(MeetServer.tryParse(match[1]!), match[2]!);
  }

  /// Reads the `/j/:code?server=` route. Without `server` the link belongs to
  /// [home]; an invalid `server` never falls back to it.
  static MeetingLink? fromRoute({required String code, required String? server, required MeetServer? home}) =>
      _create(server == null ? home : MeetServer.tryParse(server), code);

  static MeetingLink? _create(MeetServer? server, String code) =>
      server == null || !_code.hasMatch(code) ? null : MeetingLink._(server, code);

  static final _link = RegExp(r'^https://([^/?#]+)/j/([^/?#]+)/?$', caseSensitive: false);

  /// 16 random bytes in base64url.
  static final _code = RegExp(r'^[A-Za-z0-9_-]{22}$');

  /// Backend that issued the link.
  final MeetServer server;

  /// Secret part of the link.
  final String code;

  /// The link itself.
  Uri get uri => server.origin.replace(path: '/j/$code');

  /// Route of the join page for this link, see [fromRoute].
  String location({required MeetServer? home}) => Uri(
    path: '/j/$code',
    queryParameters: server == home ? null : {'server': server.authority},
  ).toString();

  @override
  bool operator ==(Object other) => other is MeetingLink && other.server == server && other.code == code;

  @override
  int get hashCode => Object.hash(server, code);
}
