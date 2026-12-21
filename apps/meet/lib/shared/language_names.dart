import 'package:ecochain_meet_app/i18n/strings.g.dart';

/// Each language of the app in its own name.
const _names = {'uz': 'Özbekça', 'ru': 'Русский', 'en': 'English'};

/// Name of [locale] in that language.
String languageName(AppLocale locale) => _names[locale.languageCode] ?? locale.languageTag;
