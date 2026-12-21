import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/routes.dart';
import 'package:ecochain_meet_app/shared/widgets/language_menu.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Narrow centered column with a way home: the link can be the first page.
class JoinScaffold extends StatelessWidget {
  const JoinScaffold({super.key, required this.children, this.maxWidth = 420});

  final List<Widget> children;

  /// Width of the content column.
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        key: const Key('join.home'),
        tooltip: context.t.join.home,
        onPressed: () => context.go(AppRoutes.initial),
        icon: const Icon(Icons.home_outlined),
      ),
      title: Text(context.t.join.title),
      actions: const [
        LanguageMenu(),
        SizedBox(width: AppSpacing.sm),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    ),
  );
}
