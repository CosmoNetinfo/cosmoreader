import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

PdfPageLayout readerLayout(
  List<PdfPage> pages,
  PdfViewerParams params,
  String mode,
) {
  final rects = <Rect>[];
  final margin = params.margin;
  if (mode == 'single') {
    final height =
        pages.fold(0.0, (v, p) => math.max(v, p.height)) + margin * 2;
    var x = margin;
    for (final page in pages) {
      rects.add(
        Rect.fromLTWH(x, (height - page.height) / 2, page.width, page.height),
      );
      x += page.width + margin;
    }
    return PdfPageLayout(pageLayouts: rects, documentSize: Size(x, height));
  }
  final columns = mode == 'double' ? 2 : 1;
  final maxWidth = pages.fold(0.0, (v, p) => math.max(v, p.width));
  final width = maxWidth * columns + margin * (columns + 1);
  var y = margin;
  for (var i = 0; i < pages.length; i += columns) {
    final row = pages.skip(i).take(columns).toList();
    final height = row.fold(0.0, (v, p) => math.max(v, p.height));
    for (var c = 0; c < row.length; c++) {
      rects.add(
        Rect.fromLTWH(
          margin + c * (maxWidth + margin) + (maxWidth - row[c].width) / 2,
          y,
          row[c].width,
          row[c].height,
        ),
      );
    }
    y += height + margin;
  }
  return PdfPageLayout(pageLayouts: rects, documentSize: Size(width, y));
}
