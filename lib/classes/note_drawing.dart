import 'dart:convert';
import 'dart:math' as math;

/// Version of the vector drawing document JSON schema.
const int noteDrawingFormatVersion = 1;

class NoteDrawingFormatException implements Exception {
  final String message;

  const NoteDrawingFormatException(this.message);

  @override
  String toString() => 'NoteDrawingFormatException: $message';
}

class NoteDrawingPoint {
  final double x;
  final double y;

  const NoteDrawingPoint(this.x, this.y);

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory NoteDrawingPoint.fromJson(dynamic value) {
    if (value is List && value.length >= 2) {
      return NoteDrawingPoint(
        _parseFinite(value[0], 'point.x'),
        _parseFinite(value[1], 'point.y'),
      );
    }
    if (value is Map) {
      return NoteDrawingPoint(
        _parseFinite(value['x'], 'point.x'),
        _parseFinite(value['y'], 'point.y'),
      );
    }
    throw const NoteDrawingFormatException('Invalid drawing point.');
  }
}

double _parseFinite(dynamic value, String field) {
  final parsed = value is num ? value.toDouble() : double.tryParse('$value');
  if (parsed == null || !parsed.isFinite) {
    throw NoteDrawingFormatException('Invalid $field.');
  }
  return parsed;
}

int _parseColor(dynamic value) {
  if (value is int) return value & 0xFFFFFFFF;
  if (value is num) return value.toInt() & 0xFFFFFFFF;
  final text = value?.toString() ?? '';
  final hex = text.startsWith('#') ? text.substring(1) : text;
  final parsed = int.tryParse(hex, radix: 16);
  if (parsed == null) {
    throw const NoteDrawingFormatException('Invalid stroke color.');
  }
  return parsed & 0xFFFFFFFF;
}

class NoteStroke {
  /// Fraction of the canvas width, so strokes keep their visual weight when
  /// the drawing is rendered at different sizes.
  final double width;

  /// ARGB color value.
  final int color;
  final bool erase;
  final List<NoteDrawingPoint> points;

  const NoteStroke({
    required this.width,
    required this.color,
    required this.points,
    this.erase = false,
  });

  bool get isEmpty => points.isEmpty;

  Map<String, dynamic> toJson() => {
    't': erase ? 'e' : 'p',
    'c': color,
    'w': width,
    'p': [
      for (final point in points) [point.x, point.y],
    ],
  };

  factory NoteStroke.fromJson(dynamic value) {
    if (value is! Map) {
      throw const NoteDrawingFormatException('Invalid stroke.');
    }
    final width = _parseFinite(value['w'], 'stroke.width');
    if (width <= 0 || width > 0.5) {
      throw const NoteDrawingFormatException('Invalid stroke width.');
    }
    final color = _parseColor(value['c']);
    final erase = value['t'] == 'e' || value['erase'] == true;
    final rawPoints = value['p'];
    if (rawPoints is! List || rawPoints.isEmpty) {
      throw const NoteDrawingFormatException('Stroke has no points.');
    }
    if (rawPoints.length > 200000) {
      throw const NoteDrawingFormatException('Stroke has too many points.');
    }
    final points = rawPoints.map(NoteDrawingPoint.fromJson).toList();
    return NoteStroke(width: width, color: color, erase: erase, points: points);
  }
}

class NoteDrawingDocument {
  final int version;
  final double canvasWidth;
  final double canvasHeight;
  final List<NoteStroke> strokes;

  const NoteDrawingDocument({
    this.version = noteDrawingFormatVersion,
    required this.canvasWidth,
    required this.canvasHeight,
    this.strokes = const [],
  });

  bool get isEmpty => strokes.every((stroke) => stroke.isEmpty);

  double get aspectRatio => canvasHeight <= 0 ? 1 : canvasWidth / canvasHeight;

  NoteDrawingDocument copyWith({
    double? canvasWidth,
    double? canvasHeight,
    List<NoteStroke>? strokes,
  }) {
    return NoteDrawingDocument(
      version: version,
      canvasWidth: canvasWidth ?? this.canvasWidth,
      canvasHeight: canvasHeight ?? this.canvasHeight,
      strokes: strokes ?? this.strokes,
    );
  }

  Map<String, dynamic> toJson() => {
    'v': version,
    'w': canvasWidth,
    'h': canvasHeight,
    'strokes': [for (final stroke in strokes) stroke.toJson()],
  };

  String toJsonString() => jsonEncode(toJson());

  factory NoteDrawingDocument.fromJson(dynamic value) {
    if (value is! Map) {
      throw const NoteDrawingFormatException('Invalid drawing document.');
    }
    final version = value['v'] is num
        ? (value['v'] as num).toInt()
        : int.tryParse('${value['v']}');
    if (version != noteDrawingFormatVersion) {
      throw NoteDrawingFormatException('Unsupported drawing version: $version');
    }
    final canvasWidth = _parseFinite(value['w'], 'canvasWidth');
    final canvasHeight = _parseFinite(value['h'], 'canvasHeight');
    if (canvasWidth <= 0 ||
        canvasHeight <= 0 ||
        canvasWidth > 20000 ||
        canvasHeight > 20000) {
      throw const NoteDrawingFormatException('Invalid canvas dimensions.');
    }
    final rawStrokes = value['strokes'];
    if (rawStrokes is! List) {
      throw const NoteDrawingFormatException('Invalid strokes list.');
    }
    if (rawStrokes.length > 50000) {
      throw const NoteDrawingFormatException('Too many strokes.');
    }
    final strokes = <NoteStroke>[];
    for (final rawStroke in rawStrokes) {
      final stroke = NoteStroke.fromJson(rawStroke);
      strokes.add(
        NoteStroke(
          width: stroke.width,
          color: stroke.color,
          erase: stroke.erase,
          points: [
            for (final point in stroke.points)
              NoteDrawingPoint(
                point.x.clamp(0.0, canvasWidth).toDouble(),
                point.y.clamp(0.0, canvasHeight).toDouble(),
              ),
          ],
        ),
      );
    }
    return NoteDrawingDocument(
      version: noteDrawingFormatVersion,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      strokes: strokes,
    );
  }

  factory NoteDrawingDocument.fromJsonString(String raw) {
    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (error) {
      throw NoteDrawingFormatException('Invalid drawing JSON: $error');
    }
    return NoteDrawingDocument.fromJson(decoded);
  }

  /// Builds a document sized to the supplied viewport aspect with a logical
  /// width of 1200 units.
  static NoteDrawingDocument forViewport(SizeLike viewport) {
    final width = 1200.0;
    final aspect = viewport.height <= 0
        ? 0.75
        : (viewport.width / viewport.height).clamp(0.35, 3.0).toDouble();
    final height = (width / aspect).clamp(500.0, 5000.0).toDouble();
    return NoteDrawingDocument(canvasWidth: width, canvasHeight: height);
  }

  /// Sanitizes a value to a finite range and helper for stroke widths.
  static double clampWidth(double value) =>
      value.isFinite ? value.clamp(0.001, 0.2).toDouble() : 0.008;

  static double normalizedDistance(
    double x1,
    double y1,
    double x2,
    double y2,
  ) => math.sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
}

class SizeLike {
  final double width;
  final double height;

  const SizeLike(this.width, this.height);
}
