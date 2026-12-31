import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Stockage clé/valeur persistant des données affichées hors ligne.
///
/// Les valeurs sont des documents JSON (`Map`, `List`, `String`, `num`,
/// `bool`) : aucun adaptateur généré n'est nécessaire et le contenu reste
/// inspectable lors d'une migration de schéma.
abstract interface class LocalCache {
  /// Écrit [document] sous [key]. Un document `null` supprime l'entrée.
  Future<void> write(String key, Object? document);

  /// Lit l'entrée [key], ou null si elle est absente ou illisible.
  Future<Object?> read(String key);
}

/// Ouvre la boîte Hive physique. Injectable pour les tests unitaires.
typedef HiveBoxLoader = Future<Box<String>> Function();

/// Cache persistant sur disque, adossé à Hive.
///
/// Une seule boîte (`tonde_cache`) contient des chaînes JSON : les documents
/// métier évoluent sans exiger de régénérer un adaptateur, et une entrée
/// corrompue est ignorée plutôt que de faire échouer le démarrage.
///
/// **Jamais de bascule définitive en mémoire.** Une ouverture lente (disque
/// occupé au démarrage à froid) ne doit plus condamner toute la session à ne
/// rien enregistrer sur disque : c'est ce qui faisait réapparaître
/// l'onboarding et reperdre la langue française après quelques heures.
/// Les écritures faites avant l'ouverture sont mises en attente, relues en
/// mémoire immédiatement, puis **écrites dans Hive dès que la boîte s'ouvre**.
/// Un échec d'ouverture n'est jamais mémorisé : la tentative suivante réessaie
/// le vrai disque.
final class HiveLocalCache implements LocalCache {
  HiveLocalCache({
    HiveBoxLoader? boxLoader,
    Duration? openBudget,
    Duration? retryDelay,
  }) : _boxLoader = boxLoader ?? _openDefaultBox,
       _openBudget = openBudget ?? defaultOpenBudget,
       _retryDelay = retryDelay ?? defaultRetryDelay;

  static const String boxName = 'tonde_cache';

  /// Plafond d'une tentative d'ouverture de la boîte.
  static const Duration defaultOpenBudget = Duration(seconds: 8);

  /// Délai minimum avant une nouvelle tentative après un échec, pour ne pas
  /// insister sur un disque momentanément bloqué à chaque appel.
  static const Duration defaultRetryDelay = Duration(seconds: 2);

  final HiveBoxLoader _boxLoader;
  final Duration _openBudget;
  final Duration _retryDelay;

  Box<String>? _box;
  Future<Box<String>?>? _opening;
  DateTime? _retryAfter;

  /// Écritures pas encore persistées : `null` signifie une suppression.
  final Map<String, String?> _pending = <String, String?>{};

  /// Lecture immédiate des écritures en attente (en mémoire, le temps que le
  /// disque s'ouvre).
  final Map<String, String> _memory = <String, String>{};

  /// File de sérialisation : les lectures/écritures et le vidage vers Hive
  /// s'exécutent l'un après l'autre sans concurrence sur `_pending`.
  Future<void> _lock = Future<void>.value();

  static Future<Box<String>> _openDefaultBox() async {
    await Hive.initFlutter();
    return Hive.openBox<String>(boxName);
  }

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _lock = _lock.then((_) async {
      try {
        completer.complete(await action());
      } on Object catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  /// Récupère la boîte disque ouverte, ou null si le disque ne répond pas
  /// encore. Un échec ne bloque jamais les prochaines tentatives.
  Future<Box<String>?> _ensureBox() async {
    final current = _box;
    if (current != null && current.isOpen) {
      await _flushPending(current);
      return current;
    }
    final retry = _retryAfter;
    if (retry != null && DateTime.now().isBefore(retry)) {
      return null;
    }
    final pendingOpen = _opening;
    if (pendingOpen != null) {
      return pendingOpen;
    }
    final future = _openAndFlush();
    _opening = future;
    try {
      return await future;
    } finally {
      if (identical(_opening, future)) {
        _opening = null;
      }
    }
  }

  Future<Box<String>?> _openAndFlush() async {
    try {
      final box = await _boxLoader().timeout(_openBudget);
      if (box.isOpen) {
        _box = box;
      }
      _retryAfter = null;
      await _flushPending(box);
      return box;
    } on Object catch (error, stackTrace) {
      _retryAfter = DateTime.now().add(_retryDelay);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'tonde',
          context: ErrorDescription(
            'ouverture du cache local (nouvel essai au prochain accès)',
          ),
        ),
      );
      return null;
    }
  }

  Future<void> _flushPending(Box<String> box) async {
    if (_pending.isEmpty) {
      return;
    }
    for (final entry in _pending.entries.toList(growable: false)) {
      final key = entry.key;
      final raw = entry.value;
      if (raw == null) {
        await box.delete(key);
      } else {
        await box.put(key, raw);
      }
      // Supprimé uniquement si personne n'a réécrit la clé entre-temps.
      if (_pending[key] == raw) {
        _pending.remove(key);
        _memory.remove(key);
      }
    }
  }

  @override
  Future<Object?> read(String key) => _synchronized(() async {
    final box = await _ensureBox();
    final raw = box != null ? (box.get(key) ?? _memory[key]) : _memory[key];
    if (raw == null) {
      return null;
    }
    try {
      return jsonDecode(raw);
    } on FormatException {
      // Entrée corrompue : traitée comme absente plutôt que bloquer.
      if (box != null) {
        await box.delete(key);
      }
      _pending.remove(key);
      _memory.remove(key);
      return null;
    }
  });

  @override
  Future<void> write(String key, Object? document) => _synchronized(() async {
    final box = await _ensureBox();
    if (document == null) {
      if (box != null) {
        await box.delete(key);
        _pending.remove(key);
      } else {
        _pending[key] = null;
      }
      _memory.remove(key);
      return;
    }
    final raw = jsonEncode(document);
    if (box != null) {
      await box.put(key, raw);
      _pending.remove(key);
      _memory.remove(key);
    } else {
      // Conservé pour lecture immédiate ET pour écriture différée sur disque.
      _memory[key] = raw;
      _pending[key] = raw;
    }
  });
}

/// Cache volatil, utilisé par les tests et les aperçus.
///
/// L'application réelle surcharge `localCacheProvider` avec [HiveLocalCache]
/// dans `main()`.
final class MemoryLocalCache implements LocalCache {
  final Map<String, Object?> _documents = <String, Object?>{};

  @override
  Future<Object?> read(String key) async => _documents[key];

  @override
  Future<void> write(String key, Object? document) async {
    if (document == null) {
      _documents.remove(key);
      return;
    }
    _documents[key] = document;
  }
}
