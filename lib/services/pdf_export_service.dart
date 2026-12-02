import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';
import '../models/annotation.dart';
import '../widgets/viewer/annotation_canvas.dart';

/// Produces a separate, flattened copy. The source PDF is never overwritten.
class PdfExportService {
  Future<Uint8List> export(
    PdfDocument document,
    List<Annotation> annotations,
  ) async {
    final output = pw.Document();
    for (final page in document.pages) {
      final scale = math.min(2.0, 1800 / math.max(page.width, page.height));
      final bitmap = await page.render(
        fullWidth: page.width * scale,
        fullHeight: page.height * scale,
      );
      if (bitmap == null) {
        throw StateError('Impossibile renderizzare pagina ${page.pageNumber}');
      }
      final image = await bitmap.createImage();
      bitmap.dispose();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImage(image, ui.Offset.zero, ui.Paint());
      AnnotationPainter(
        annotations.where((a) => a.pageNumber == page.pageNumber).toList(),
      ).paint(canvas, ui.Size(image.width.toDouble(), image.height.toDouble()));
      final picture = recorder.endRecording();
      final composite = await picture.toImage(image.width, image.height);
      final bytes = await composite.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      composite.dispose();
      picture.dispose();
      if (bytes == null) throw StateError('Esportazione immagine fallita');
      final png = pw.MemoryImage(bytes.buffer.asUint8List());
      output.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(page.width, page.height),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(
            png,
            width: page.width,
            height: page.height,
            fit: pw.BoxFit.fill,
          ),
        ),
      );
    }
    return output.save();
  }
}
