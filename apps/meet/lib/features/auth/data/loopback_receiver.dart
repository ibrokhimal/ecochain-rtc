/// Receives the login redirect of the browser on `http://127.0.0.1:<port>`
/// (RFC 8252). Desktop only; the web build gets a stub that cannot start.
library;

export 'platform/loopback_receiver_io.dart' if (dart.library.js_interop) 'platform/loopback_receiver_web.dart';
