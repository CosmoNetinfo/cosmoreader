import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../models/annotation.dart';

/// Coordinates are stored as page fractions, so zoom and layout do not move marks.
class AnnotationCanvas extends StatefulWidget {
  final List<Annotation> annotations;
  final AnnotationType? tool;
  final Color color;
  final ValueChanged<Map<String, dynamic>> onCreate;
  final ValueChanged<Annotation> onNote;
  const AnnotationCanvas({
    super.key,
    required this.annotations,
    required this.tool,
    required this.color,
    required this.onCreate,
    required this.onNote,
  });
  @override
  State<AnnotationCanvas> createState() => _AnnotationCanvasState();
}

class _AnnotationCanvasState extends State<AnnotationCanvas> {
  List<List<double>> _points = [];
  List<double> _point(Offset p, Size size) => [
    (p.dx / size.width).clamp(0, 1),
    (p.dy / size.height).clamp(0, 1),
  ];
  void _finish() {
    if (_points.length > 1) widget.onCreate({'points': _points});
    setState(() => _points = []);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: AnnotationPainter(
                widget.annotations,
                draft: _points,
                draftType: widget.tool,
                draftColor: widget.color,
              ),
            ),
          ),
          if (widget.tool != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.tool == AnnotationType.note
                  ? (e) => widget.onCreate({
                      'point': _point(e.localPosition, size),
                    })
                  : null,
              onPanStart: widget.tool == AnnotationType.note
                  ? null
                  : (e) => setState(
                      () => _points = [_point(e.localPosition, size)],
                    ),
              onPanUpdate: widget.tool == AnnotationType.note
                  ? null
                  : (e) => setState(
                      () =>
                          _points = [..._points, _point(e.localPosition, size)],
                    ),
              onPanEnd: widget.tool == AnnotationType.note
                  ? null
                  : (_) => _finish(),
              onPanCancel: () => setState(() => _points = []),
            ),
          if (widget.tool == null)
            for (final note in widget.annotations.where(
              (a) => a.type == AnnotationType.note,
            ))
              Positioned(
                left: ((note.data['point'][0] as num) * size.width).clamp(
                  0,
                  (size.width - 40).clamp(0, double.infinity),
                ),
                top: ((note.data['point'][1] as num) * size.height).clamp(
                  0,
                  (size.height - 40).clamp(0, double.infinity),
                ),
                child: IconButton(
                  tooltip: note.data['text'] as String,
                  onPressed: () => widget.onNote(note),
                  icon: const Icon(Icons.sticky_note_2, color: Colors.amber),
                ),
              ),
        ],
      );
    },
  );
}

class AnnotationPainter extends CustomPainter {
  final List<Annotation> annotations;
  final List<List<double>> draft;
  final AnnotationType? draftType;
  final Color draftColor;
  AnnotationPainter(
    this.annotations, {
    this.draft = const [],
    this.draftType,
    this.draftColor = Colors.yellow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final a in annotations) {
      _paint(
        canvas,
        size,
        a.type,
        a.data,
        Color(int.parse(a.colorHex, radix: 16)),
      );
    }
    if (draftType != null && draft.isNotEmpty) {
      _paint(canvas, size, draftType!, {'points': draft}, draftColor);
    }
  }

  void _paint(
    Canvas canvas,
    Size size,
    AnnotationType type,
    Map<String, dynamic> data,
    Color color,
  ) {
    Offset offset(dynamic p) => Offset(
      (p[0] as num).toDouble() * size.width,
      (p[1] as num).toDouble() * size.height,
    );
    final paint = Paint()..color = color;
    if (type == AnnotationType.note) {
      final point = offset(data['point']);
      final width = (size.width * .28).clamp(math.min(80.0, size.width), size.width).toDouble();
      final text = TextPainter(
        text: TextSpan(
          text: data['text'] as String,
          style: TextStyle(color: Colors.black, fontSize: size.width * .019),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: math.max(1.0, width - 12));
      final left = point.dx.clamp(0.0, size.width - width);
      final top = point.dy.clamp(
        0.0,
        (size.height - text.height - 12).clamp(0.0, size.height),
      );
      canvas.drawRect(
        Rect.fromLTWH(left, top, width, text.height + 12),
        paint..color = color.withValues(alpha: .92),
      );
      text.paint(canvas, Offset(left + 6, top + 6));
      return;
    }
    final points = (data['points'] as List).map(offset).toList();
    if (points.length < 2) return;
    if (type == AnnotationType.highlight) {
      canvas.drawRect(
        Rect.fromPoints(points.first, points.last),
        paint..color = color.withValues(alpha: .35),
      );
    } else {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = size.width * .004,
      );
    }
  }

  @override
  bool shouldRepaint(covariant AnnotationPainter oldDelegate) => true;
}
