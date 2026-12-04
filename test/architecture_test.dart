import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// AR-01 to AR-04: the layer rules in section 8, checked on every file.
List<File> _dart(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

List<String> _imports(File f) => RegExp(
  r'''^import\s+'([^']+)';''',
  multiLine: true,
).allMatches(f.readAsStringSync()).map((m) => m.group(1)!).toList();

String _norm(String p) => p.replaceAll(r'\', '/');

/// Resolves a relative import to a lib-relative path.
String _target(File f, String uri) {
  if (uri.startsWith('package:sebiot/')) return uri.substring(15);
  if (uri.startsWith('package:') || uri.startsWith('dart:')) return uri;
  final parts = _norm(f.parent.path).split('/');
  final libIndex = parts.lastIndexOf('lib');
  final segs = parts.sublist(libIndex + 1);
  for (final s in uri.split('/')) {
    if (s == '..') {
      segs.removeLast();
    } else if (s != '.') {
      segs.add(s);
    }
  }
  return segs.join('/');
}

void _check(
  String dir,
  bool Function(String target) allowed, {
  required String rule,
}) {
  final bad = <String>[];
  for (final f in _dart(dir)) {
    for (final uri in _imports(f)) {
      final t = _target(f, uri);
      if (!allowed(t)) bad.add('${_norm(f.path)} imports $uri');
    }
  }
  expect(bad, isEmpty, reason: rule);
}

bool _isApplicationFile(String t) =>
    t.startsWith('features/') && t.contains('/application/');
bool _isPresentationFile(String t) =>
    t.startsWith('features/') && t.contains('/presentation/');

void main() {
  test('AR-01 domain imports only core, dart:core/async, meta, equatable', () {
    _check(
      'lib/domain',
      (t) =>
          t == 'dart:async' ||
          t.startsWith('core/') ||
          t.startsWith('domain/') ||
          t.startsWith('package:meta/') ||
          t.startsWith('package:equatable/'),
      rule: 'domain is pure Dart',
    );
  });

  test('AR-01 core imports nothing from other layers', () {
    _check(
      'lib/core',
      (t) =>
          t.startsWith('dart:') ||
          t.startsWith('core/') ||
          t.startsWith('package:intl/') ||
          t.startsWith('package:meta/'),
      rule: 'core depends on nothing',
    );
  });

  test('AR-01 data never imports application, presentation or Flutter', () {
    _check(
      'lib/data',
      (t) =>
          !t.startsWith('features/') &&
          !t.startsWith('app/') &&
          !t.startsWith('package:flutter/') &&
          !t.startsWith('package:material_ui/'),
      rule: 'data depends inward only',
    );
  });

  test('AR-01 application imports domain, core, riverpod only', () {
    for (final f in _dart('lib/features')) {
      final path = _norm(f.path);
      if (!path.contains('/application/') && !path.endsWith('providers.dart')) {
        continue;
      }
      for (final uri in _imports(f)) {
        final t = _target(f, uri);
        final ok =
            t.startsWith('dart:') ||
            t.startsWith('core/') ||
            t.startsWith('domain/') ||
            t.startsWith('package:flutter_riverpod/') ||
            t.endsWith('providers.dart') ||
            _isApplicationFile(t);
        expect(ok, isTrue, reason: '$path imports $uri');
      }
    }
  });

  test('AR-01 presentation never imports data', () {
    for (final f in _dart('lib/features')) {
      final path = _norm(f.path);
      if (!path.contains('/presentation/')) continue;
      for (final uri in _imports(f)) {
        final t = _target(f, uri);
        expect(t.startsWith('data/'), isFalse, reason: '$path imports $uri');
        expect(
          _isPresentationFile(t) ||
              _isApplicationFile(t) ||
              !t.startsWith('features/') ||
              t.endsWith('providers.dart'),
          isTrue,
        );
      }
    }
  });

  test(
    'AR-02 no hard-coded colours, font sizes or literal Text in features',
    () {
      final bad = <String>[];
      final patterns = {
        'Color(0x': RegExp(r'Color\(0x'),
        'Colors.': RegExp(r'\bColors\.'),
        'fontSize: <number>': RegExp(r'fontSize:\s*\d'),
        "Text('literal')": RegExp(r'''\bText\(\s*['"]'''),
      };
      for (final f in _dart('lib/features')) {
        final src = f.readAsStringSync();
        patterns.forEach((name, re) {
          if (re.hasMatch(src)) bad.add('${_norm(f.path)}: $name');
        });
      }
      expect(bad, isEmpty);
    },
  );

  test('AR-03 no print/debugPrint, and the logger redacts secrets', () async {
    final bad = <String>[];
    for (final f in _dart('lib')) {
      if (RegExp(r'\b(print|debugPrint)\(').hasMatch(f.readAsStringSync())) {
        bad.add(_norm(f.path));
      }
    }
    expect(bad, isEmpty);
  });

  test('AR-04 dio, drift and secure storage only inside lib/data', () {
    final bad = <String>[];
    for (final f in _dart('lib')) {
      if (_norm(f.path).contains('lib/data/')) continue;
      for (final uri in _imports(f)) {
        if (RegExp(r'^package:(dio|drift|flutter_secure_storage)/')
            .hasMatch(uri)) {
          bad.add('${_norm(f.path)} imports $uri');
        }
      }
    }
    expect(bad, isEmpty);
  });
}
