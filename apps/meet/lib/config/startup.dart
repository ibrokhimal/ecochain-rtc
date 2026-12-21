import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/widgets/rejoin_card.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meet_app/storage/last_meeting.dart';

// appgen:imports — `appgen make service` adds imports above this line.

Future<void> appStartup(ProviderContainer container) async {
  // The meeting screens (shared package) speak the app's language.
  MeetingStrings.language = LocaleSettings.currentLocale.languageCode;
  LocaleSettings.getLocaleStream().listen((locale) => MeetingStrings.language = locale.languageCode);
  await container.read(authServiceProvider).init();
  // A meeting link is a key to the meeting: keep it no longer than it is offered.
  final last = container.read(lastMeetingProvider);
  if (last.joinedAt case final at? when DateTime.now().difference(at) > rejoinWindow) {
    await container.read(lastMeetingProvider.notifier).clear();
  }
  // appgen:services — `appgen make service` adds init calls above this line.
}
