import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:tonde/app/bootstrap.dart';
import 'package:tonde/core/offline/local_cache.dart';
import 'package:tonde/core/offline/local_cache_provider.dart';
import 'package:tonde/core/settings/settings_providers.dart';

/// Boîte Hive factice adossée à une « mémoire disque » partagée, qui survit au
/// redémarrage d'une instance [HiveLocalCache] à l'autre.
class _DiskBox implements Box<String> {
  _DiskBox(this.disk);

  final Map<String, String> disk;

  @override
  bool get isOpen => true;

  @override
  String? get(dynamic key, {String? defaultValue}) => disk[key] ?? defaultValue;

  @override
  Future<void> put(dynamic key, String value) async {
    disk[key.toString()] = value;
  }

  @override
  Future<void> delete(dynamic key) async {
    disk.remove(key.toString());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'une ouverture disque lente au premier démarrage ne fait pas perdre '
    'l’onboarding ni la langue française au redémarrage 10 h plus tard',
    () async {
      final disk = <String, String>{};
      var slowDisk = true;

      Future<Box<String>> loader() async {
        if (slowDisk) {
          // Simule un disque très lent au démarrage à froid : dépasse le budget.
          await Future<void>.delayed(const Duration(seconds: 1));
        }
        return _DiskBox(disk);
      }

      final session1 = HiveLocalCache(
        boxLoader: loader,
        openBudget: const Duration(milliseconds: 60),
        retryDelay: const Duration(milliseconds: 10),
      );

      // Pendant cette session, l'utilisateur termine l'onboarding et choisit fr.
      await session1.write(TondeBootstrap.onboardingKey, true);
      await session1.write('settings.locale', 'fr');

      // Tant que le disque n'a pas répondu, la session courante lit ses choix.
      expect(await session1.read(TondeBootstrap.onboardingKey), isTrue);
      expect(await session1.read('settings.locale'), 'fr');

      // Le disque finit par répondre : le prochain accès réessaie le VRAI disque
      // et y écrit les choix mis en attente (plus de bascule définitive en RAM).
      slowDisk = false;
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await session1.read('settings.locale');
      expect(disk, isNotEmpty, reason: 'écritures reportées dans Hive');

      // 10 heures plus tard, Android a tué l'application : nouvelle instance,
      // nouveau processus, disque lisible immédiatement.
      final session2 = HiveLocalCache(boxLoader: () async => _DiskBox(disk));
      expect(await session2.read(TondeBootstrap.onboardingKey), isTrue);
      expect(await session2.read('settings.locale'), 'fr');
    },
  );

  test(
    'une ouverture en échec n’est jamais mémorisée comme définitive',
    () async {
      var attempts = 0;
      final disk = <String, String>{};
      final cache = HiveLocalCache(
        openBudget: const Duration(milliseconds: 100),
        retryDelay: Duration.zero,
        boxLoader: () async {
          attempts++;
          if (attempts == 1) {
            throw StateError('hive indisponible temporairement');
          }
          return _DiskBox(disk);
        },
      );

      await cache.write('k', 'valeur');
      expect(disk['k'], isNull, reason: 'premier essai refusé, en attente');

      // Essai suivant : réouverture réussie et vidage de la file.
      expect(await cache.read('k'), 'valeur');
      expect(attempts, greaterThanOrEqualTo(2));
      expect(disk['k'], '"valeur"');
    },
  );

  test('une suppression faite hors connexion est propagée au disque', () async {
    final disk = <String, String>{'settings.locale': '"en"'};
    var offline = true;
    final cache = HiveLocalCache(
      openBudget: const Duration(milliseconds: 40),
      retryDelay: Duration.zero,
      boxLoader: () async {
        if (offline) {
          throw StateError('offline');
        }
        return _DiskBox(disk);
      },
    );

    await cache.write('settings.locale', null);
    expect(await cache.read('settings.locale'), isNull);

    offline = false;
    expect(await cache.read('settings.locale'), isNull);
    expect(disk.containsKey('settings.locale'), isFalse);
  });

  test('LocaleNotifier restaure le français enregistré sur disque', () async {
    final disk = <String, String>{'settings.locale': '"fr"'};
    final cache = HiveLocalCache(boxLoader: () async => _DiskBox(disk));
    final container = ProviderContainer(
      overrides: [localCacheProvider.overrideWithValue(cache)],
    );
    addTearDown(container.dispose);

    container.read(localeProvider);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(container.read(localeProvider), const Locale('fr'));
  });

  test(
    'LocaleNotifier : un choix fait pendant une lecture disque lente prime sur le disque',
    () async {
      final disk = <String, String>{'settings.locale': '"en"'};
      final cache = HiveLocalCache(
        boxLoader: () async {
          await Future<void>.delayed(const Duration(milliseconds: 40));
          return _DiskBox(disk);
        },
      );
      final container = ProviderContainer(
        overrides: [localCacheProvider.overrideWithValue(cache)],
      );
      addTearDown(container.dispose);

      // Lance la restauration asynchrone depuis le disque (« en »).
      container.read(localeProvider);
      // L'utilisateur choisit « fr » AVANT la fin de la lecture disque.
      await container.read(localeProvider.notifier).select(const Locale('fr'));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(container.read(localeProvider), const Locale('fr'));
      expect(disk['settings.locale'], '"fr"');
    },
  );
}
