import 'dart:io';

import 'package:debrjournya/core/config/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the version shown in D2 is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    final name = line.substring('version:'.length).trim().split('+').first;
    expect(appVersion, name);
  });
}
