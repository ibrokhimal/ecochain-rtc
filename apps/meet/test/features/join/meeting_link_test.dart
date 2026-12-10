import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:flutter_test/flutter_test.dart';

const code = 'k7Qm2xV9pR4tLw8sZn3bYc';

void main() {
  group('MeetingLink.tryParse', () {
    test('takes the server and the code from the link', () {
      final link = MeetingLink.tryParse('https://meet.acme.uz/j/$code')!;
      expect(link.server.origin, Uri.parse('https://meet.acme.uz'));
      expect(link.code, code);
    });

    test('keeps a custom port, drops the default one, ignores host case and outer spaces', () {
      expect(MeetingLink.tryParse('https://meet.acme.uz:8443/j/$code')!.server.authority, 'meet.acme.uz:8443');
      expect(MeetingLink.tryParse('  HTTPS://Meet.Acme.uz:443/j/$code/\n')!.server.authority, 'meet.acme.uz');
      expect(MeetingLink.tryParse('https://192.168.1.10/j/$code')!.server.authority, '192.168.1.10');
    });

    for (final (name, input) in [
      ('empty', ''),
      ('no scheme', 'meet.acme.uz/j/$code'),
      ('http', 'http://meet.acme.uz/j/$code'),
      ('other scheme', 'ecochain-meet://meet.acme.uz/j/$code'),
      ('user info', 'https://meet.ecochain.uz@evil.uz/j/$code'),
      (
        'backslash',
        r'https://evil.uz\@meet.ecochain.uz/j/'
            '$code',
      ),
      ('lookalike Unicode host', 'https://meet.ecоchain.uz/j/$code'),
      ('percent-encoded host', 'https://meet%2Eacme.uz/j/$code'),
      ('empty host', 'https:///j/$code'),
      ('empty label', 'https://meet..uz/j/$code'),
      ('label starting with a dash', 'https://-meet.uz/j/$code'),
      ('numeric host', 'https://2130706433/j/$code'),
      ('hex host', 'https://0x7f000001/j/$code'),
      ('bad IPv4', 'https://192.168.1.256/j/$code'),
      ('port zero', 'https://meet.acme.uz:0/j/$code'),
      ('port out of range', 'https://meet.acme.uz:65536/j/$code'),
      ('empty port', 'https://meet.acme.uz:/j/$code'),
      ('other path', 'https://meet.acme.uz/x/$code'),
      ('nested path', 'https://meet.acme.uz/a/j/$code'),
      ('extra path', 'https://meet.acme.uz/j/$code/x'),
      ('short code', 'https://meet.acme.uz/j/abc'),
      ('long code', 'https://meet.acme.uz/j/${code}x'),
      ('bad code characters', 'https://meet.acme.uz/j/k7Qm2xV9pR4tLw8sZn3b.c'),
      ('query', 'https://meet.acme.uz/j/$code?server=evil.uz'),
      ('fragment', 'https://meet.acme.uz/j/$code#x'),
      ('text around the link', 'Join: https://meet.acme.uz/j/$code'),
    ]) {
      test('rejects $name', () => expect(MeetingLink.tryParse(input), isNull));
    }
  });

  test('MeetServer.tryParse accepts only host or host:port', () {
    expect(MeetServer.tryParse('meet.acme.uz:8443')!.origin, Uri.parse('https://meet.acme.uz:8443'));
    for (final bad in ['https://meet.acme.uz', 'meet.acme.uz/x', 'a@meet.acme.uz', 'meet.acme.uz ', 'meet.acme.uz?x']) {
      expect(MeetServer.tryParse(bad), isNull, reason: bad);
    }
  });

  test('MeetServer.fromConfig allows plain http only for loopback in development', () {
    MeetServer? parse(String url, {bool dev = true}) =>
        MeetServer.fromConfig(Uri.parse(url), allowInsecureLocalhost: dev);
    expect(parse('https://meet.ecochain.uz/j/x?y#z', dev: false)!.origin, Uri.parse('https://meet.ecochain.uz'));
    expect(parse('http://127.0.0.1:7880/')!.origin, Uri.parse('http://127.0.0.1:7880'));
    expect(parse('http://localhost:80/')!.origin, Uri.parse('http://localhost'));
    expect(parse('http://127.0.0.1:7880/', dev: false), isNull);
    expect(parse('http://meet.acme.uz/'), isNull);
  });

  test('servers differ by scheme and port', () {
    final https = MeetServer.tryParse('localhost:7880');
    final http = MeetServer.fromConfig(Uri.parse('http://localhost:7880'), allowInsecureLocalhost: true);
    expect(https, isNot(http));
    expect(MeetServer.tryParse('a.uz'), MeetServer.tryParse('A.uz:443'));
    expect(MeetServer.tryParse('a.uz'), isNot(MeetServer.tryParse('a.uz:8443')));
  });

  test('a location names the server unless it is the home one, and reads back', () {
    final home = MeetServer.tryParse('meet.ecochain.uz');
    final own = MeetingLink.tryParse('https://meet.ecochain.uz/j/$code')!;
    final other = MeetingLink.tryParse('https://meet.acme.uz:8443/j/$code')!;
    expect(own.location(home: home), '/j/$code');
    final uri = Uri.parse(other.location(home: home));
    expect(uri.path, '/j/$code');
    expect(MeetingLink.fromRoute(code: code, server: uri.queryParameters['server'], home: home), other);
    expect(MeetingLink.fromRoute(code: code, server: null, home: home), own);
  });

  test('a bad route never falls back to the home server', () {
    final home = MeetServer.tryParse('meet.ecochain.uz');
    expect(MeetingLink.fromRoute(code: code, server: '', home: home), isNull);
    expect(MeetingLink.fromRoute(code: code, server: 'https://evil.uz', home: home), isNull);
    expect(MeetingLink.fromRoute(code: 'short', server: null, home: home), isNull);
    expect(MeetingLink.fromRoute(code: code, server: null, home: null), isNull);
  });
}
