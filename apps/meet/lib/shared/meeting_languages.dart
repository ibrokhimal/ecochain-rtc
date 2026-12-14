import 'package:ecochain_meet_app/core/i18n/locale.dart';
import 'package:ecochain_meet_app/core/storage/app_settings.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Each language in its own name.
const _names = {'uz': 'O‘zbekcha', 'ru': 'Русский', 'en': 'English'};

/// The app's languages for the settings panel of the meeting screen. Reading
/// the current one through [context] rebuilds the caller when it changes.
MeetingLanguages meetingLanguages(BuildContext context, WidgetRef ref) => MeetingLanguages(
  names: {for (final locale in AppLocale.values) locale.languageTag: _names[locale.languageCode] ?? locale.languageTag},
  current: TranslationProvider.of(context).locale.languageTag,
  onChanged: (tag) => ref.read(appSettingsProvider.notifier).changeLocale(AppLocaleUtils.parse(tag)),
);
