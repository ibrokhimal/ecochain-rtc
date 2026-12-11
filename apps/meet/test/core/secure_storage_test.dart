import 'package:ecochain_meet_app/core/storage/secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('macOS uses the login keychain, which a sandboxed app without keychain-access-groups can write', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final options = container.read(secureStorageProvider).mOptions;
    expect(
      options,
      isA<MacOsOptions>().having((o) => o.usesDataProtectionKeychain, 'usesDataProtectionKeychain', isFalse),
    );
  });
}
