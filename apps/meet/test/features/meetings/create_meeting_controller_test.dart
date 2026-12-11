import 'package:ecochain_meet_app/features/join/data/created_meeting.dart';
import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/meetings/presentation/create_meeting_controller.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth.dart';
import '../join/fake_backend.dart';

class NoTokenAuth extends AuthService {
  NoTokenAuth(super.ref);

  @override
  Future<String?> validAccessToken() async => null;
}

void main() {
  late FakeBackend backend;

  ProviderContainer container({AuthService Function(Ref ref) auth = SignedInAuth.new}) {
    final c = ProviderContainer(
      overrides: [
        joinHttpAdapterProvider.overrideWithValue(backend),
        homeServerProvider.overrideWithValue(MeetServer.tryParse('meet.ecochain.uz')),
        authServiceProvider.overrideWith(auth),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<Object?> create(ProviderContainer c) async {
    final sub = c.listen(createMeetingControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await c
        .read(createMeetingControllerProvider.notifier)
        .create(title: ' Sinov ', guestsAllowed: true, lobbyEnabled: false);
    final state = c.read(createMeetingControllerProvider);
    return state.hasError ? state.error : state.value;
  }

  setUp(() => backend = FakeBackend());

  test('201 gives the link of the new meeting', () async {
    backend.replies = [
      (201, {'id': 'mt_1', 'url': 'https://meet.ecochain.uz/j/$code'}, const <String, String>{}),
    ];
    final created = await create(container());
    expect(created, isA<CreatedMeeting>().having((m) => m.link.code, 'code', code));
    expect(backend.requests.single.data, {'title': 'Sinov', 'guests_allowed': true, 'lobby_enabled': false});
  });

  for (final (status, wire, expected) in [
    (403, 'forbidden', JoinErrorCode.forbidden),
    (503, 'auth_unavailable', JoinErrorCode.authUnavailable),
    (400, 'bad_request', JoinErrorCode.badRequest),
  ]) {
    test('$status $wire is ${expected.name}', () async {
      backend.replies = [FakeBackend.error(status, wire)];
      expect(await create(container()), isA<JoinFailure>().having((e) => e.code, 'code', expected));
    });
  }

  test('no token is loginRequired without a request', () async {
    expect(
      await create(container(auth: NoTokenAuth.new)),
      isA<JoinFailure>().having((e) => e.code, 'code', JoinErrorCode.loginRequired),
    );
    expect(backend.requests, isEmpty);
  });
}
