import 'package:ecochain_meet_app/features/join/data/created_meeting.dart';
import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'create_meeting_controller.g.dart';

/// Creates a meeting on the home server as the signed-in staff member.
///
/// The value is the new meeting once created. Errors are [JoinFailure].
@riverpod
class CreateMeetingController extends _$CreateMeetingController {
  @override
  AsyncValue<CreatedMeeting?> build() => const AsyncData(null);

  Future<void> create({required String title, required bool guestsAllowed, required bool lobbyEnabled}) async {
    if (state.isLoading) return;
    final home = ref.read(homeServerProvider);
    if (home == null) {
      state = AsyncError(const JoinFailure(JoinErrorCode.unknown), StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    try {
      final created = await ref
          .read(joinApiProvider(home))
          .createMeeting(title: title.trim(), guestsAllowed: guestsAllowed, lobbyEnabled: lobbyEnabled);
      if (ref.mounted) state = AsyncData(created);
    } on JoinFailure catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
    }
  }
}
