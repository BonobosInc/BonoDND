import 'dart:math' as math;

import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:material_ui/material_ui.dart';

const Color noteDrawingPaperColor = Color(0xFFF4EBDD);
const Color noteDrawingInkColor = Color(0xFF201A15);

class NoteDrawingPainter extends CustomPainter {
  final NoteDrawingDocument document;
  final Color paperColor;
  final bool paintPaper;

  const NoteDrawingPainter(
    this.document, {
    this.paperColor = noteDrawingPaperColor,
    this.paintPaper = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (document.canvasWidth <= 0 || document.canvasHeight <= 0) return;
    if (paintPaper) {
      canvas.drawRect(Offset.zero & size, Paint()..color = paperColor);
    }
    final scaleX = size.width / document.canvasWidth;
    final scaleY = size.height / document.canvasHeight;
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final stroke in document.strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true
        ..strokeWidth = math.max(0.5, stroke.width * size.width)
        ..color = stroke.erase ? Colors.transparent : Color(stroke.color)
        ..blendMode = stroke.erase ? BlendMode.clear : BlendMode.srcOver;
      final points = [
        for (final point in stroke.points)
          Offset(
            point.x.clamp(0.0, document.canvasWidth) * scaleX,
            point.y.clamp(0.0, document.canvasHeight) * scaleY,
          ),
      ];
      if (points.length == 1) {
        canvas.drawCircle(
          points.first,
          paint.strokeWidth / 2,
          Paint()
            ..color = stroke.erase ? Colors.transparent : Color(stroke.color)
            ..blendMode = stroke.erase ? BlendMode.clear : BlendMode.srcOver,
        );
        continue;
      }
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      if (points.length == 2) {
        path.lineTo(points.last.dx, points.last.dy);
      } else {
        for (var i = 1; i < points.length - 1; i++) {
          final current = points[i];
          final next = points[i + 1];
          final mid = Offset(
            (current.dx + next.dx) / 2,
            (current.dy + next.dy) / 2,
          );
          path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
        }
        final last = points.last;
        path.lineTo(last.dx, last.dy);
      }
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NoteDrawingPainter oldDelegate) {
    return oldDelegate.document != document ||
        oldDelegate.paperColor != paperColor ||
        oldDelegate.paintPaper != paintPaper;
  }
}

class NoteDrawingView extends StatelessWidget {
  final NoteDrawingDocument? document;
  final double? width;
  final double borderRadius;
  final bool showBorder;

  const NoteDrawingView({
    super.key,
    required this.document,
    this.width,
    this.borderRadius = 12,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final doc = document;
    final child = doc == null
        ? AspectRatio(
            aspectRatio: 4 / 3,
            child: ColoredBox(
              color: noteDrawingPaperColor,
              child: Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: Colors.brown.shade300,
                ),
              ),
            ),
          )
        : AspectRatio(
            aspectRatio: doc.aspectRatio,
            child: CustomPaint(painter: NoteDrawingPainter(doc)),
          );
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: width == null ? child : SizedBox(width: width, child: child),
    );
    if (!showBorder) return clipped;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.border.withValues(alpha: 0.8)),
      ),
      child: clipped,
    );
  }
}
