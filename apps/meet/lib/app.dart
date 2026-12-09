import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ecochain_meet_app/core/modules/module_registry.dart';
import 'package:ecochain_meet_app/core/router/app_router.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Ecochain Meet',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(appRouterProvider),
      // Meeting screens are styled by ecochain_meeting_ui (Messenger design
      // tokens), not core AppTheme. Light only, like the meeting UI.
      theme: meetingTheme(),
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => wrapWithModules(child ?? const SizedBox.shrink()),
    );
  }
}
