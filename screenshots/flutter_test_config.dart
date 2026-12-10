import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/features/dashboard/presentation/widgets/animated_sphere.dart';
import 'package:tonde/features/tracking/presentation/widgets/queue_status_badge.dart';

/// Configuration des captures d'écran de revue de design.
///
/// Ces tests ne vérifient rien : ils photographient les écrans clés, avec les
/// vraies polices, pour relire le rendu sans téléphone. Ils vivent hors de
/// `test/` pour ne jamais faire échouer la CI : `flutter test screenshots
/// --update-goldens` les régénère (workflow `design-screenshots.yml`).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  AnimatedSphereWidget.animationsEnabled = false;
  QueueStatusBadge.animationsEnabled = false;
  await _loadFonts();
  await testMain();
}

/// Charge les polices déclarées par l'application et Roboto (police Android
/// par défaut), sinon `flutter_test` dessine des rectangles à la place du texte.
Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json'))
          as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    final loader = FontLoader(family.replaceFirst(RegExp(r'^packages/[^/]+/'), ''));
    final packaged = FontLoader(family);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      final data = rootBundle.load(font['asset'] as String);
      loader.addFont(data);
      packaged.addFont(data);
    }
    await loader.load();
    await packaged.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    return;
  }
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) {
    return;
  }
  final roboto = FontLoader('Roboto');
  for (final file in dir.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name.startsWith('Roboto') && name.endsWith('.ttf')) {
      final bytes = file.readAsBytesSync();
      roboto.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await roboto.load();
}
