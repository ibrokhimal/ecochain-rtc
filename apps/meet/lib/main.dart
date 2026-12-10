import 'package:ecochain_meet_app/app.dart';
import 'package:ecochain_meet_app/core/bootstrap.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

Future<void> main() {
  // Meeting links are `/j/<code>`, not `/#/j/<code>`. No effect off the web.
  usePathUrlStrategy();
  return bootstrap(() => const App());
}
