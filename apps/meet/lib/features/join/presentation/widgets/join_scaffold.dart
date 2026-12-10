import 'package:ecochain_meet_app/core/theme/app_spacing.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/routes.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Narrow centered column with a way home: the link can be the first page.
class JoinScaffold extends StatelessWidget {
  const JoinScaffold({super.key, required this.children});

  final List<Widget> children;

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
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    ),
  );
}
