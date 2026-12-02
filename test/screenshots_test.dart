import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cosmonet_reader/app.dart';
import 'widget_test.dart' show demoFiles, seed;

// Render the real Flutter library; regenerate intentionally with --update-goldens.
void main() {
  for (final entry in {
    'desktop': const Size(1440, 900),
    'mobile': const Size(390, 844)
  }.entries) {
    testWidgets('Library ${entry.key} screenshot', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      seed(demoFiles());
      await tester.pumpWidget(
          const RepaintBoundary(key: ValueKey('screen'), child: CosmoNetApp()));
      await tester.runAsync(() => precacheImage(
          const AssetImage('assets/icon.png'),
          tester.element(find.byType(CosmoNetApp))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(find.byKey(const ValueKey('screen')),
          matchesGoldenFile('../docs/images/library-${entry.key}.png'));
    });
  }
}
