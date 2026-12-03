import 'package:flutter/material.dart';

/// Completes after the closing transition has unmounted dialog text fields.
/// Locally owned controllers can then be disposed safely by the caller.
Future<T?> showMeetingDialog<T>({required BuildContext context, required WidgetBuilder builder}) async {
  final route = DialogRoute<T>(context: context, builder: builder);
  final result = await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  return result;
}
