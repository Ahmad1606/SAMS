// Checks the 3-layer architecture:
//
//   lib/screen (application)  ->  lib/controller (business logic)  ->  lib/model (data)
//
// A layer may only import layers BELOW it. lib/core (config, theme, formatting)
// is shared by every layer.
//
// lib/services holds the Firebase code. It implements the data-layer
// interfaces (e.g. CompetitionRepository) and is only wired in by main.dart,
// so screens, controllers and models never depend on Firebase.
// Run with `flutter test`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

/// Import lines in [dir] that point into any of the [forbidden] lib folders.
List<String> _violations(String dir, List<String> forbidden) {
  final bad = <String>[];
  for (final f in _dartFiles(dir)) {
    for (final line in f.readAsLinesSync()) {
      if (!line.startsWith('import ') && !line.startsWith('export ')) continue;
      for (final folder in forbidden) {
        if (line.contains('package:sams/$folder/')) bad.add('${f.path}: $line');
      }
    }
  }
  return bad;
}

void main() {
  test('Data layer (model) does not depend on controller or screen', () {
    expect(_violations('lib/model', ['controller', 'screen']), isEmpty);
  });

  test('Business logic layer (controller) does not depend on screen', () {
    expect(_violations('lib/controller', ['screen']), isEmpty);
  });

  test('Controller and model layers contain no Flutter widgets', () {
    final bad = <String>[];
    for (final f in [..._dartFiles('lib/controller'), ..._dartFiles('lib/model')]) {
      for (final line in f.readAsLinesSync()) {
        if (line.contains('package:flutter/material.dart') || line.contains('package:flutter/widgets.dart')) {
          bad.add('${f.path}: $line');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('Firebase code is only in lib/services (and main.dart / firebase_options.dart)', () {
    final bad = <String>[];
    for (final f in [..._dartFiles('lib/screen'), ..._dartFiles('lib/controller'), ..._dartFiles('lib/model')]) {
      for (final line in f.readAsLinesSync()) {
        if (line.startsWith('import ') && (line.contains('package:cloud_firestore/') || line.contains('package:firebase_core/'))) {
          bad.add('${f.path}: $line');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('Screens, controllers and models do not import lib/services', () {
    expect(_violations('lib/screen', ['services']), isEmpty);
    expect(_violations('lib/controller', ['services']), isEmpty);
    expect(_violations('lib/model', ['services']), isEmpty);
  });

  test('Services do not depend on screens or controllers and contain no widgets', () {
    expect(_violations('lib/services', ['screen', 'controller']), isEmpty);
    final bad = <String>[];
    for (final f in _dartFiles('lib/services')) {
      for (final line in f.readAsLinesSync()) {
        if (line.contains('package:flutter/material.dart') || line.contains('package:flutter/widgets.dart')) {
          bad.add('${f.path}: $line');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('Screens reach data only through controllers', () {
    final bad = <String>[];
    for (final f in _dartFiles('lib/screen')) {
      final src = f.readAsStringSync();
      if (src.contains('package:sams/model/repository/')) bad.add('${f.path}: imports model/repository');
      if (RegExp(r'\.db\.').hasMatch(src)) bad.add('${f.path}: reads the DataStore directly');
    }
    expect(bad, isEmpty);
  });
}
