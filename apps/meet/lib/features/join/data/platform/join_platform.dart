/// Platform parts of joining by link: an HTTP adapter that never follows
/// redirects, and opening another server's page in the browser.
library;

export 'join_platform_io.dart' if (dart.library.js_interop) 'join_platform_web.dart';
