import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';

/// Prod flavour: real backend from --dart-define API_BASE_URL and WS_URL.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(buildScope(overrides: prodOverrides(), child: const SebApp()));
}
