import 'package:go_router/go_router.dart';
import 'package:ecochain_meet_app/features/join/presentation/join_link_page.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/meet_page.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/meeting_results_page.dart';

// appgen:imports — `appgen make feature` adds imports above this line.

abstract final class AppRoutes {
  static const String initial = MeetPage.path;

  static final List<RouteBase> routes = [
    GoRoute(path: MeetPage.path, name: MeetPage.name, builder: (context, state) => const MeetPage()),
    GoRoute(
      path: MeetingResultsPage.path,
      name: MeetingResultsPage.name,
      builder: (context, state) => const MeetingResultsPage(),
    ),
    GoRoute(
      path: JoinLinkPage.path,
      name: JoinLinkPage.name,
      builder: (context, state) => JoinLinkPage(
        code: state.pathParameters['code']!,
        server: state.uri.queryParameters['server'],
      ),
    ),
    // appgen:routes — `appgen make feature` adds routes above this line.
  ];
}
