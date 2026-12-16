import 'dart:io';

import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/widgets/note_drawing_view.dart';
import 'package:material_ui/material_ui.dart';

/// Displays an image file with an optional non-destructive vector annotation
/// overlay. The caller is responsible for giving this widget the same aspect
/// ratio as the image.
class NoteImageView extends StatelessWidget {
  final String path;
  final NoteDrawingDocument? annotation;
  final BoxFit fit;
  final ImageErrorWidgetBuilder? errorBuilder;

  const NoteImageView({
    super.key,
    required this.path,
    this.annotation,
    this.fit = BoxFit.contain,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final doc = annotation;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          File(path),
          fit: fit,
          errorBuilder:
              errorBuilder ??
              (_, _, _) => const Center(
                child: Icon(Icons.broken_image_outlined, size: 32),
              ),
        ),
        if (doc != null && !doc.isEmpty)
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: NoteDrawingPainter(doc, paintPaper: false),
                child: const SizedBox.expand(),
              ),
            ),
          ),
      ],
    );
  }
}
