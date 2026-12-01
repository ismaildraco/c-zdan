import 'dart:io';

import 'package:cuzdan/core/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Ayarlar’daki sürüm pubspec.yaml ile aynıdır', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    final version = line.split(':')[1].trim().split('+').first;

    expect(appVersion, version);
  });
}
