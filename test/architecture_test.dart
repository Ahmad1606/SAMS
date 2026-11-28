// Checks the 3-layer architecture:
//
//   lib/screen (application)  ->  lib/controller (business logic)  ->  lib/model (data)
//
// A layer may only import layers BELOW it. lib/core (config, theme, formatting)
// is shared by every layer. Run with `flutter test`.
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
