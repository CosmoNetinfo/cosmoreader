import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdfrx/pdfrx.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cosmonet_reader/services/search_service.dart';
import 'package:cosmonet_reader/services/pdf_export_service.dart';
import 'package:cosmonet_reader/services/annotation_service.dart';
import 'package:cosmonet_reader/services/database_service.dart';
import 'package:cosmonet_reader/models/annotation.dart';
import 'package:cosmonet_reader/utils/reader_layout.dart';
import 'package:cosmonet_reader/widgets/viewer/annotation_canvas.dart';
import 'package:cosmonet_reader/widgets/viewer/annotation_toolbar.dart';
import 'package:cosmonet_reader/widgets/viewer/search_bar_overlay.dart';
import 'package:cosmonet_reader/screens/pdf_viewer_screen.dart';
import 'package:cosmonet_reader/theme/app_theme.dart';

void main() {
  late Directory temp;
  late File source;
  late PdfDocument document;
  bool openedViewer = false;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('reader-features-');
    sqfliteFfiInit();
    await databaseFactoryFfi.setDatabasesPath(temp.path);
    Pdfrx.cacheDirectoryPath = temp.path;
    await pdfrxFlutterInitialize(dismissPdfiumWasmWarnings: true);
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(build: (_) => pw.Text('CosmoNet reader. PDF reader, offline.')),
    );
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (_) => pw.Text('Second page: READER.'),
      ),
    );
    source = File('${temp.path}/fixture.pdf');
    await source.writeAsBytes(await pdf.save());
    document = await PdfDocument.openFile(source.path);
  });
  tearDownAll(() async {
    if (openedViewer) await (await DatabaseService().database).close();
    await document.dispose();
    await temp.delete(recursive: true);
  });

  test(
    'Search extracts actual PDF text, repeated matches and page numbers',
    () async {
      final service = SearchService();
      final matches = await service.searchInDocument(
        source.path,
        'reader',
        document: document,
      );
      expect(matches.length, 3);
      expect(matches.map((m) => m.pageIndex), [1, 1, 2]);
      expect(matches.every((m) => m.rect.isNotEmpty), isTrue);
      expect(
        await service.searchInDocument(
          source.path,
          'unavailable',
          document: document,
        ),
        isEmpty,
      );
      expect(
        await service.searchInDocument(source.path, '', document: document),
        isEmpty,
      );
      expect(
        await service.searchInDocument(
          source.path,
          'reader',
          document: document,
          cancelled: () => true,
        ),
        isEmpty,
      );
      // Owns and releases a separate document when no shared viewer is supplied.
      expect((await service.searchInDocument(source.path, 'READER')).length, 3);
      expect(
        (await document.pages.first.loadText())!.fullText,
        contains('CosmoNet'),
      );
    },
  );

  test(
    'All reading modes keep every mixed-size page inside document bounds',
    () {
      for (final mode in ['single', 'continuous', 'double']) {
        final layout = readerLayout(
          document.pages,
          const PdfViewerParams(),
          mode,
        );
        expect(layout.pageLayouts.length, 2);
        for (final rect in layout.pageLayouts) {
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.top, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(layout.documentSize.width));
          expect(rect.bottom, lessThanOrEqualTo(layout.documentSize.height));
        }
        if (mode == 'single' || mode == 'double') {
          expect(
            layout.pageLayouts[1].left,
            greaterThan(layout.pageLayouts[0].right),
          );
        }
        if (mode == 'continuous') {
          expect(
            layout.pageLayouts[1].top,
            greaterThan(layout.pageLayouts[0].bottom),
          );
        }
      }
    },
  );

  test(
    'Annotations survive SQLite reopen, update and deletion without crossing documents',
    () async {
      sqfliteFfiInit();
      final path = '${temp.path}/annotations.db';
      Future<Database> open() => databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE annotations (id INTEGER PRIMARY KEY AUTOINCREMENT, file_path TEXT, page_number INTEGER, type TEXT, data TEXT, color TEXT, created_at TEXT)',
            );
          },
        ),
      );
      var db = await open();
      var service = AnnotationService(
        databaseService: DatabaseService.withDatabase(db),
      );
      final id = await service.addAnnotation(
        Annotation(
          filePath: source.path,
          pageNumber: 1,
          type: AnnotationType.note,
          data: {
            'point': [.2, .3],
            'text': 'Nota iniziale',
          },
          colorHex: 'ffffeb3b',
          createdAt: DateTime(2026),
        ),
      );
      await db.close();
      db = await open();
      service = AnnotationService(
        databaseService: DatabaseService.withDatabase(db),
      );
      final saved = (await service.getAnnotationsForFile(source.path)).single;
      expect(saved.data['text'], 'Nota iniziale');
      expect(saved.id, id);
      await service.updateAnnotation(
        Annotation(
          id: id,
          filePath: source.path,
          pageNumber: 1,
          type: saved.type,
          data: {...saved.data, 'text': 'Nota aggiornata'},
          colorHex: saved.colorHex,
          createdAt: saved.createdAt,
        ),
      );
      expect(
        (await service.getAnnotationsForFile(source.path)).single.data['text'],
        'Nota aggiornata',
      );
      expect(await service.getAnnotationsForFile('other.pdf'), isEmpty);
      await service.deleteAnnotation(id);
      expect(await service.getAnnotationsForFile(source.path), isEmpty);
      await db.close();
    },
  );

  testWidgets(
    'Export reopens as PDF with visible marks and leaves original intact',
    (tester) async {
      await tester.runAsync(() async {
        final original = await source.readAsBytes();
        final annotations = [
          Annotation(
            filePath: source.path,
            pageNumber: 1,
            type: AnnotationType.highlight,
            data: {
              'points': [
                [.1, .1],
                [.4, .4],
              ],
            },
            colorHex: 'ffffeb3b',
            createdAt: DateTime(2026),
          ),
          Annotation(
            filePath: source.path,
            pageNumber: 1,
            type: AnnotationType.drawing,
            data: {
              'points': [
                [.2, .5],
                [.5, .6],
                [.7, .4],
              ],
            },
            colorHex: 'fff48fb1',
            createdAt: DateTime(2026),
          ),
          Annotation(
            filePath: source.path,
            pageNumber: 2,
            type: AnnotationType.note,
            data: {
              'point': [.2, .3],
              'text': 'Nota esportata',
            },
            colorHex: 'ffffeb3b',
            createdAt: DateTime(2026),
          ),
        ];
        final bytes = await PdfExportService().export(document, annotations);
        final output = File('${temp.path}/export.pdf');
        await output.writeAsBytes(bytes);
        final exported = await PdfDocument.openFile(output.path);
        expect(exported.pages.length, 2);
        expect(exported.pages[1].width, closeTo(document.pages[1].width, .1));
        final plain = await document.pages[0].render(
          fullWidth: 300,
          fullHeight: 420,
        );
        final marked = await exported.pages[0].render(
          fullWidth: 300,
          fullHeight: 420,
        );
        var changed = 0;
        for (var i = 0; i < plain!.pixels.length; i++) {
          if (plain.pixels[i] != marked!.pixels[i]) changed++;
        }
        expect(changed, greaterThan(1000));
        plain.dispose();
        marked!.dispose();
        await exported.dispose();
        expect(await source.readAsBytes(), orderedEquals(original));
      });
    },
  );

  testWidgets(
    'Drawing gestures produce normalized data and note taps are placed on page',
    (tester) async {
      Map<String, dynamic>? created;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 200,
              height: 300,
              child: AnnotationCanvas(
                annotations: const [],
                tool: AnnotationType.drawing,
                color: Colors.yellow,
                onCreate: (data) => created = data,
                onNote: (_) {},
              ),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byType(AnnotationCanvas));
      await tester.dragFrom(
        box.topLeft + const Offset(20, 30),
        const Offset(100, 120),
      );
      await tester.pump();
      expect(created!['points'], isNotEmpty);
      expect(
        (created!['points'] as List).every(
          (p) => p[0] >= 0 && p[0] <= 1 && p[1] >= 0 && p[1] <= 1,
        ),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Annotation and search tools fit a 320 pixel screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    void noop() {}
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SearchBarOverlay(
                onSearch: (_) {},
                onClose: noop,
                onNext: noop,
                onPrevious: noop,
                totalMatches: 120,
                currentMatch: 2,
              ),
              AnnotationToolbar(
                activeType: AnnotationType.highlight,
                activeColor: Colors.yellow,
                onTypeSelected: (_) {},
                onColorSelected: (_) {},
                onClose: noop,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Actual reader searches, adds a note, reloads it and changes layout',
    (tester) async {
      openedViewer = true;
      SharedPreferences.setMockInitialValues({
        'pref_show_resume_dialog': false,
      });
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMessageHandler(
        'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
        (_) async => const StandardMessageCodec().encodeMessage([null]),
      );
      Future<void> waitFor(bool Function() condition) async {
        for (var i = 0; i < 120; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump(const Duration(milliseconds: 30));
          if (condition()) return;
        }
        fail(
          'Reader did not complete its asynchronous operation: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()}',
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: PdfViewerScreen(filePath: source.path),
        ),
      );
      await waitFor(() => find.text('1 / 2').evaluate().isNotEmpty);
      await tester.tap(find.byTooltip('Cerca nel PDF'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'reader');
      await tester.pump(const Duration(milliseconds: 400));
      await waitFor(() => find.text('1 / 3 risultati').evaluate().isNotEmpty);
      await tester.tap(find.byTooltip('Risultato successivo'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2 / 3 risultati'), findsOneWidget);
      await tester.tap(find.byTooltip('Chiudi ricerca'));
      await tester.pump();
      await tester.tap(find.byTooltip('Altri strumenti'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annotazioni'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aggiungi una nota'));
      await tester.pump();
      await waitFor(() => find.byType(AnnotationCanvas).evaluate().isNotEmpty);
      final canvas = find.byType(AnnotationCanvas).first;
      final visiblePage = tester
          .getRect(canvas)
          .intersect(tester.getRect(find.byType(PdfViewer)));
      await tester.tapAt(visiblePage.center);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Nota persistente');
      await tester.tap(find.text('Salva nota'));
      await tester.pumpAndSettle();
      await waitFor(
        () => tester
            .widgetList<AnnotationCanvas>(find.byType(AnnotationCanvas))
            .any((c) => c.annotations.isNotEmpty),
      );
      await tester.tap(find.byTooltip('Chiudi strumenti'));
      await tester.pump();
      await tester.tap(find.byTooltip('Altri strumenti'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modalità di lettura'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Doppia pagina'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getString('pref_view_mode'),
        'double',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: PdfViewerScreen(filePath: source.path),
        ),
      );
      await waitFor(
        () => tester
            .widgetList<AnnotationCanvas>(find.byType(AnnotationCanvas))
            .any(
              (c) => c.annotations.any(
                (a) => a.data['text'] == 'Nota persistente',
              ),
            ),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
    },
  );
}
