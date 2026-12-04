import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'data/fake/fake_backend.dart';

/// Dev flavour: runs entirely on the in-memory simulator.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final backend = FakeBackend();
  runApp(buildScope(overrides: devOverrides(backend), child: const SebApp()));
}
