import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/note_drawing.dart';

void main() {
  test('drawing document serializes vector strokes and round-trips', () {
    final doc = NoteDrawingDocument(
      canvasWidth: 1200,
      canvasHeight: 900,
      strokes: const [
        NoteStroke(
          width: 0.008,
          color: 0xFF201A15,
          points: [NoteDrawingPoint(10, 20), NoteDrawingPoint(30, 40)],
        ),
        NoteStroke(
          width: 0.016,
          color: 0xFFB33A3A,
          erase: true,
          points: [NoteDrawingPoint(30, 40), NoteDrawingPoint(50, 60)],
        ),
      ],
    );
    final jsonString = doc.toJsonString();
    final decoded = NoteDrawingDocument.fromJsonString(jsonString);
    expect(decoded.canvasWidth, 1200);
    expect(decoded.canvasHeight, 900);
    expect(decoded.strokes, hasLength(2));
    expect(decoded.strokes.first.points.first.x, 10);
    expect(decoded.strokes.first.color, 0xFF201A15);
    expect(decoded.strokes.last.erase, isTrue);
    expect(decoded.strokes.last.width, 0.016);
    expect(decoded.isEmpty, isFalse);
    expect(doc.isEmpty, isFalse);
    expect(doc.aspectRatio, closeTo(4 / 3, 0.0001));
  });

  test('empty document reports empty', () {
    final doc = NoteDrawingDocument(canvasWidth: 100, canvasHeight: 100);
    expect(doc.isEmpty, isTrue);
    expect(
      NoteDrawingDocument.fromJsonString(doc.toJsonString()).isEmpty,
      isTrue,
    );
  });

  test('viewport document adapts aspect and keeps logical width', () {
    final portrait = NoteDrawingDocument.forViewport(const SizeLike(390, 600));
    expect(portrait.canvasWidth, 1200);
    expect(
      portrait.canvasWidth / portrait.canvasHeight,
      closeTo(390 / 600, 0.001),
    );
    final landscape = NoteDrawingDocument.forViewport(
      const SizeLike(1000, 600),
    );
    expect(landscape.canvasWidth, 1200);
    expect(
      landscape.canvasWidth / landscape.canvasHeight,
      closeTo(1000 / 600, 0.001),
    );
  });

  test('invalid drawing payloads throw format exceptions', () {
    expect(
      () => NoteDrawingDocument.fromJsonString('not json'),
      throwsA(isA<NoteDrawingFormatException>()),
    );
    expect(
      () => NoteDrawingDocument.fromJson({
        'v': 99,
        'w': 100,
        'h': 100,
        'strokes': [],
      }),
      throwsA(isA<NoteDrawingFormatException>()),
    );
    expect(
      () => NoteStroke.fromJson({
        't': 'p',
        'c': 0xFF000000,
        'w': 0,
        'p': [
          [1, 2],
        ],
      }),
      throwsA(isA<NoteDrawingFormatException>()),
    );
    expect(
      () =>
          NoteStroke.fromJson({'t': 'p', 'c': 0xFF000000, 'w': 0.01, 'p': []}),
      throwsA(isA<NoteDrawingFormatException>()),
    );
    expect(
      () => NoteDrawingDocument.fromJson({
        'v': 1,
        'w': 100,
        'h': 100,
        'strokes': [
          {
            't': 'p',
            'c': 0xFF000000,
            'w': 0.01,
            'p': [
              [double.nan, 2],
            ],
          },
        ],
      }),
      throwsA(isA<NoteDrawingFormatException>()),
    );
  });

  test('points are clamped to canvas bounds on decode', () {
    final decoded = NoteDrawingDocument.fromJsonString(
      jsonEncode({
        'v': 1,
        'w': 100,
        'h': 80,
        'strokes': [
          {
            't': 'p',
            'c': 0xFFFFFFFF,
            'w': 0.01,
            'p': [
              [-10, 200],
            ],
          },
        ],
      }),
    );
    expect(decoded.strokes.single.points.single.x, 0);
    expect(decoded.strokes.single.points.single.y, 80);
  });
}
