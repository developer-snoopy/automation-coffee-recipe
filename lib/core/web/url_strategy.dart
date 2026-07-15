// Configures the browser URL strategy on Web only. `flutter_web_plugins`
// imports `dart:ui_web`, which only exists for Web compiles, so every other
// platform (and the VM test runner) must fall back to a no-op stub instead
// of importing that library unconditionally.
export 'url_strategy_stub.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart';
