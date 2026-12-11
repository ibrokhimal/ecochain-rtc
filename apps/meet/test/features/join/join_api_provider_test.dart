import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth.dart';
import 'fake_backend.dart';

void main() {
  late FakeBackend backend;
  late ProviderContainer container;
  final home = MeetServer.tryParse('meet.ecochain.uz')!;

  setUp(() {
    backend = FakeBackend();
    container = ProviderContainer(
      overrides: [
        joinHttpAdapterProvider.overrideWithValue(backend),
        homeServerProvider.overrideWithValue(home),
        authServiceProvider.overrideWith(SignedInAuth.new),
      ],
    );
    addTearDown(container.dispose);
  });

  test('the home server gets the staff token', () async {
    await container.read(joinApiProvider(home)).join(code: code);
    expect(backend.requests.single.headers['Authorization'], 'Bearer staff-token');
    expect(container.read(staffJoinProvider(home)), 'Aziza Karimova');
  });

  test('joinApiProvider gives no token to another server', () async {
    final other = MeetServer.tryParse('boshqa.uz')!;
    await container.read(joinApiProvider(other)).join(code: code, name: 'Aziz');
    final request = backend.requests.single;
    expect(request.uri.host, 'boshqa.uz');
    expect(request.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
    expect(container.read(staffJoinProvider(other)), isNull);
  });
}
