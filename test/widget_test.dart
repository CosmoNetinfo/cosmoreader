import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:cosmonet_reader/app.dart';
import 'package:cosmonet_reader/models/recent_file.dart';
import 'package:cosmonet_reader/services/recent_files_service.dart';
import 'package:cosmonet_reader/theme/app_theme.dart';
import 'package:cosmonet_reader/widgets/viewer/viewer_bottom_bar.dart';
import 'package:cosmonet_reader/widgets/viewer/viewer_toolbar.dart';

List<RecentFile> demoFiles() => List.generate(
  4,
  (i) => RecentFile(
    path:
        'C:/Documenti/${['Guida alla fotografia.pdf', 'Appunti di viaggio.pdf', 'Manuale del progetto.pdf', 'Letture di dicembre.pdf'][i]}',
    name: [
      'Guida alla fotografia.pdf',
      'Appunti di viaggio.pdf',
      'Manuale del progetto.pdf',
      'Letture di dicembre.pdf',
    ][i],
    totalPages: [128, 24, 86, 42][i],
    currentPage: [46, 12, 8, 1][i],
    lastOpened: DateTime(2026, 11, 20 - i),
    fileSize: [4.2, 1.8, 3.6, 2.1][i],
  ),
);

void seed(List<RecentFile> files) => SharedPreferences.setMockInitialValues({
  'recent_files': jsonEncode(files.map((f) => f.toJson()).toList()),
});

void main() {
  setUp(() {
    seed([]);
    PackageInfo.setMockInitialValues(
      appName: 'CosmoNet Reader',
      packageName: 'info.cosmonet.cosmonet_reader',
      version: '2.0.2',
      buildNumber: '3',
      buildSignature: '',
    );
  });

  for (final size in [
    const Size(320, 740),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(1024, 768),
    const Size(1440, 900),
  ]) {
    testWidgets('Library fits ${size.width} with empty and populated history', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const CosmoNetApp());
      await tester.pumpAndSettle();
      expect(find.text('CosmoNet Reader'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      seed(demoFiles());
      await tester.pumpWidget(const CosmoNetApp());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Guida alla fotografia.pdf'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Guida alla fotografia.pdf'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Filtering handles matches, no results and clear', (
    tester,
  ) async {
    seed(demoFiles());
    await tester.pumpWidget(const CosmoNetApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'FOTOGRAFIA');
    await tester.pumpAndSettle();
    expect(find.text('Guida alla fotografia.pdf'), findsOneWidget);
    expect(find.text('Appunti di viaggio.pdf'), findsNothing);
    await tester.enterText(find.byType(TextField), 'inesistente');
    await tester.pumpAndSettle();
    expect(find.text('Nessun documento trovato'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancella filtro'));
    await tester.pumpAndSettle();
    expect(find.text('Appunti di viaggio.pdf'), findsOneWidget);
  });

  testWidgets(
    'Removing from history and returning from settings refreshes library',
    (tester) async {
      seed(demoFiles());
      await tester.pumpWidget(const CosmoNetApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Azioni per Guida alla fotografia.pdf'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rimuovi dai recenti'));
      await tester.pumpAndSettle();
      expect((await RecentFilesService().getRecentFiles()).length, 3);
      await tester.tap(find.byTooltip('Impostazioni'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Svuota recenti'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Svuota recenti'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Svuota recenti'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('La tua prossima lettura parte da qui.'),
        findsOneWidget,
      );
    },
  );

  test('Recent files respect the saved limit', () async {
    SharedPreferences.setMockInitialValues({'pref_max_recent': 5});
    final service = RecentFilesService();
    for (var i = 0; i < 8; i++) {
      await service.addFile(
        RecentFile(
          path: '$i.pdf',
          name: '$i.pdf',
          totalPages: 1,
          currentPage: 1,
          lastOpened: DateTime(2026),
          fileSize: 1,
        ),
      );
    }
    final files = await service.getRecentFiles();
    expect(files.length, 5);
    expect(files.first.name, '7.pdf');
  });

  testWidgets('Reader controls fit narrow screens and safely handle loading', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var zoomed = false;
    void noop() {}
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Column(
            children: [
              ViewerToolbar(
                fileName: 'Un nome molto lungo per il documento.pdf',
                onBack: noop,
                onSearch: noop,
                onBookmark: noop,
                onAnnotations: noop,
                onOutline: noop,
                onInfo: noop,
                onZoomIn: () => zoomed = true,
                onZoomOut: noop,
              ),
              const Spacer(),
              ViewerBottomBar(
                currentPage: 1,
                totalPages: 0,
                onPageChanged: (_) => fail('No pages while loading'),
                onThumbnails: noop,
                onBookmarksList: noop,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('— / —'), findsOneWidget);
    await tester.tap(find.byTooltip('Altri strumenti'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aumenta zoom'));
    await tester.pumpAndSettle();
    expect(zoomed, isTrue);
  });

  testWidgets('Library supports larger accessibility text', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    seed(demoFiles());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const CosmoNetApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
