import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/theme/dnd_typography.dart';

void main() {
  test('micro typography tokens never drop below 12 logical pixels', () {
    final tokens = <String, TextStyle>{
      'labelSmall': DndTypography.labelSmall,
      'caption': DndTypography.caption,
      'captionStrong': DndTypography.captionStrong,
      'meta': DndTypography.meta,
      'overline': DndTypography.overline,
      'badge': DndTypography.badge,
    };
    for (final entry in tokens.entries) {
      expect(entry.value.fontSize, greaterThanOrEqualTo(12), reason: entry.key);
      expect(entry.value.fontFamily, DndTypography.sansFamily);
    }
    expect(DndTypography.bodyLarge.fontWeight, FontWeight.w400);
    expect(DndTypography.titleSmall.fontSize, 14);
    expect(DndTypography.button.fontSize, 14.5);
  });

  test('app themes expose no text style below 12px', () {
    for (final theme in [DndTheme.dark(), DndTheme.light()]) {
      final text = theme.textTheme;
      for (final style in [
        text.displayLarge,
        text.displayMedium,
        text.displaySmall,
        text.headlineLarge,
        text.headlineMedium,
        text.headlineSmall,
        text.titleLarge,
        text.titleMedium,
        text.titleSmall,
        text.bodyLarge,
        text.bodyMedium,
        text.bodySmall,
        text.labelLarge,
        text.labelMedium,
        text.labelSmall,
      ]) {
        expect(style?.fontSize, greaterThanOrEqualTo(12));
      }
    }
  });

  test('no raw micro font sizes or shared-component font sizes remain', () {
    final fontSizePattern = RegExp(r'fontSize:\s*([0-9]+(?:\.[0-9]+)?)');
    final rawMicro = <String>[];
    final rawShared = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll('\\', '/');
      if (path.endsWith('theme/dnd_typography.dart')) continue;
      final source = entity.readAsStringSync();
      for (final match in fontSizePattern.allMatches(source)) {
        final size = double.parse(match.group(1)!);
        final line = source.substring(0, match.start).split('\n').length;
        if (size < 12) rawMicro.add('$path:$line (${match.group(1)})');
        final isShared =
            path.startsWith('lib/widgets/') ||
            path == 'lib/theme/dnd_theme.dart';
        if (isShared) rawShared.add('$path:$line (${match.group(1)})');
      }
    }
    expect(rawMicro, isEmpty, reason: 'Raw text below 12px found');
    expect(rawShared, isEmpty, reason: 'Shared components must use tokens');
  });
}
