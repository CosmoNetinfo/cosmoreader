import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Use the SDK's licensed Roboto files instead of the test runner's box font.
// Resolving the SDK via package_config keeps this independent of machine paths.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final configFile = File('.dart_tool/package_config.json');
  final config =
      jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;
  final flutter = (config['packages'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'flutter');
  final root = configFile.absolute.uri.resolve('${flutter['rootUri']}/');
  final fonts = root.resolve('../../bin/cache/artifacts/material_fonts/');
  for (final family in ['Roboto']) {
    final loader = FontLoader(family);
    for (final name in ['regular', 'medium', 'bold']) {
      final bytes =
          await File.fromUri(fonts.resolve('roboto-$name.ttf')).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons');
  icons.addFont(File.fromUri(fonts.resolve('materialicons-regular.otf'))
      .readAsBytes()
      .then(ByteData.sublistView));
  await icons.load();
  await testMain();
}
