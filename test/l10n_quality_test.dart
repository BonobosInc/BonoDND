import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('German and English ARB files contain no corrupted question marks', () {
    for (final lang in ['de', 'en']) {
      final raw = File('lib/l10n/app_$lang.arb').readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final corrupted = <String>[];
      for (final entry in data.entries) {
        final value = entry.value;
        if (entry.key.startsWith('@') || value is! String) continue;
        if (RegExp(r'[A-Za-zÄÖÜäöüß]\?[A-Za-zÄÖÜäöüß]|\?\?').hasMatch(value)) {
          corrupted.add('${entry.key}: $value');
        }
      }
      expect(corrupted, isEmpty, reason: '$lang has corrupted values');
    }
  });
}
