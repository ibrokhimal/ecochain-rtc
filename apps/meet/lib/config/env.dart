/// Values from `env/<flavor>.json` (`--dart-define-from-file`), or single
/// `--dart-define=KEY=value` flags.
abstract final class Env {
  static const String flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:7880/');

  /// Login system of the staff (OIDC issuer) and this app's client id there.
  static const String oidcIssuer = String.fromEnvironment(
    'OIDC_ISSUER',
    defaultValue: 'http://localhost:8180/realms/ecochain',
  );
  static const String oidcClientId = String.fromEnvironment('OIDC_CLIENT_ID', defaultValue: 'ecochain-meet');

  static const String devLogin = String.fromEnvironment('DEV_LOGIN');
  static const String devPassword = String.fromEnvironment('DEV_PASSWORD');

  /// Signaling endpoint of the Ecochain RTC server.
  static const String rtcUrl = String.fromEnvironment('ECOCHAIN_RTC_URL', defaultValue: 'ws://127.0.0.1:7880/v1/rtc');

  /// Join form presets (development): room, identity, display name, devices.
  static const String room = String.fromEnvironment('ECOCHAIN_ROOM', defaultValue: 'demo');
  static const String identity = String.fromEnvironment('ECOCHAIN_IDENTITY', defaultValue: 'meet-user');
  static const String displayName = String.fromEnvironment('ECOCHAIN_NAME');
  static const bool microphone = bool.fromEnvironment('ECOCHAIN_MIC', defaultValue: true);
  static const bool camera = bool.fromEnvironment('ECOCHAIN_CAMERA', defaultValue: true);

  /// Joins as soon as the form opens (fetches a development token).
  static const bool autoJoin = bool.fromEnvironment('ECOCHAIN_AUTOJOIN');

  /// Accepts `ws://localhost` / `ws://127.0.0.1` without TLS.
  static bool get allowInsecureLocalhost => !isProd;

  /// The developer join form (server URL, room, development token) on the
  /// home page; production builds only take meeting links.
  static const bool showDevJoin = flavor != 'prod';

  static bool get isProd => flavor == 'prod';
  static bool get isDev => flavor == 'dev';
}
