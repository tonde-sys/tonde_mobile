import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/core/config/app_config.dart';

/// La version affichée et envoyée au serveur doit suivre `pubspec.yaml`.
///
/// Elle avait été recopiée à la main et était restée à `1.0.1` pendant sept
/// versions : l'écran « À propos », les retours clients et la table des
/// appareils annonçaient une version fausse. En release la CI fournit
/// `TONDE_APP_VERSION` depuis le tag ; ce test protège les builds locaux, les
/// seuls à utiliser la valeur par défaut.
void main() {
  test('la version par défaut suit le pubspec', () {
    final lines = File('pubspec.yaml').readAsLinesSync();
    final raw = lines.firstWhere((line) => line.startsWith('version:'));
    final version = raw.split(':').last.trim().split('+').first;

    expect(
      kAppVersion,
      version,
      reason:
          'kAppVersion ($kAppVersion) ne correspond pas à pubspec.yaml '
          '($version) : mettre à jour app_config.dart',
    );
  });
}
