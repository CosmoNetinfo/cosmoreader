import 'package:pdfrx/pdfrx.dart';

class SearchResult {
  final int pageIndex;
  final String text;
  final PdfRect rect;
  SearchResult({
    required this.pageIndex,
    required this.text,
    required this.rect,
  });
}

class SearchService {
  Future<List<SearchResult>> searchInDocument(
    String filePath,
    String query, {
    PdfDocument? document,
    bool Function()? cancelled,
  }) async {
    if (query.trim().isEmpty) return [];
    final pdf = document ?? await PdfDocument.openFile(filePath);
    try {
      final results = <SearchResult>[];
      for (final page in pdf.pages) {
        if (cancelled?.call() ?? false) return [];
        final text = await page.loadStructuredText();
        await for (final match in text.allMatches(
          query,
          caseInsensitive: true,
        )) {
          if (cancelled?.call() ?? false) return [];
          results.add(
            SearchResult(
              pageIndex: page.pageNumber,
              text: match.text,
              rect: match.bounds,
            ),
          );
        }
      }
      return results;
    } finally {
      if (document == null) await pdf.dispose();
    }
  }
}
