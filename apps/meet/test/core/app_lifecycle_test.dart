import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecochain_meet_app/core/lifecycle/app_lifecycle.dart';

void main() {
  testWidgets('appLifecycleProvider follows the app and fires onAppResumed', (tester) async {
    var resumed = 0;
    var paused = 0;
    final probe = Provider<int>((ref) {
      ref
        ..onAppResumed(() => resumed++)
        ..onAppPaused(() => paused++);
      return 0;
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(probe, (_, _) {});

    void go(AppLifecycleState s) => tester.binding.handleAppLifecycleStateChanged(s);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    go(AppLifecycleState.paused);
    expect(container.read(appLifecycleProvider), AppLifecycleState.paused);
    expect(paused, 1);

    go(AppLifecycleState.hidden);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    expect(container.read(appLifecycleProvider), AppLifecycleState.resumed);
    expect(resumed, 1);
  });
}
