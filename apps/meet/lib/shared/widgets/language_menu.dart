import 'dart:async';

import 'package:ecochain_meet_app/core/i18n/locale.dart';
import 'package:ecochain_meet_app/core/storage/app_settings.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/shared/language_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App bar button that switches the language of the whole app.
class LanguageMenu extends ConsumerWidget {
  const LanguageMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = TranslationProvider.of(context).locale;
    return PopupMenuButton<AppLocale>(
      key: const Key('language.menu'),
      tooltip: context.t.meet.language,
      icon: const Icon(Icons.translate_rounded),
      initialValue: current,
      onSelected: (locale) => unawaited(ref.read(appSettingsProvider.notifier).changeLocale(locale)),
      itemBuilder: (_) => [
        for (final locale in AppLocale.values)
          CheckedPopupMenuItem(
            key: Key('language.${locale.languageCode}'),
            value: locale,
            checked: locale == current,
            child: Text(languageName(locale)),
          ),
      ],
    );
  }
}
