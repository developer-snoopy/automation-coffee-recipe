import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// Uses the browser's path (instead of a `#` fragment) to represent the
/// current route on Web.
void configureUrlStrategy() {
  usePathUrlStrategy();
}
