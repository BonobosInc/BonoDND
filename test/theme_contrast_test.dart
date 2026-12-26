import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/theme/dnd_palette.dart';

double _luminance(Color color) {
  final value = color.toARGB32();
  double channel(int shift) {
    final c = ((value >> shift) & 0xFF) / 255.0;
    return c <= 0.03928
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final entry in {
    'dark': DndPalette.dark,
    'light': DndPalette.light,
  }.entries) {
    final p = entry.value;
    final backgrounds = {
      'background': p.background,
      'surface': p.surface,
      'card': p.card,
      'cardElevated': p.cardElevated,
    };
    final textTokens = {
      'textPrimary': p.textPrimary,
      'textSecondary': p.textSecondary,
      'textMuted': p.textMuted,
      'gold': p.gold,
      'success': p.success,
      'warning': p.warning,
      'error': p.error,
      'info': p.info,
      'health': p.health,
      'damage': p.damage,
      'accentPurple': p.accentPurple,
      'accentOrange': p.accentOrange,
      'accentTeal': p.accentTeal,
      'accentYellow': p.accentYellow,
      'accentPink': p.accentPink,
      'accentCyan': p.accentCyan,
      'sessionHost': p.sessionHost,
      'sessionJoin': p.sessionJoin,
    };

    test('${entry.key} palette text tokens meet WCAG AA on all surfaces', () {
      for (final token in textTokens.entries) {
        for (final bg in backgrounds.entries) {
          final ratio = _contrast(token.value, bg.value);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${entry.key} ${token.key} on ${bg.key} is ${ratio.toStringAsFixed(2)}:1',
          );
        }
      }
    });

    test('${entry.key} primary button gradient keeps AA text contrast', () {
      expect(
        _contrast(p.onGold, p.goldBright),
        greaterThanOrEqualTo(4.5),
        reason:
            '${entry.key} onGold on goldBright is ${_contrast(p.onGold, p.goldBright).toStringAsFixed(2)}:1',
      );
      expect(
        _contrast(p.onGold, p.gold),
        greaterThanOrEqualTo(4.5),
        reason:
            '${entry.key} onGold on gold is ${_contrast(p.onGold, p.gold).toStringAsFixed(2)}:1',
      );
    });
  }
}
