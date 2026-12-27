import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Conserve les documents cochés par le client pour chaque service.
///
/// Stocke les libellés des pièces (et non leurs index) pour survivre à un
/// changement d'ordre dans `requirements`. L'écriture disque est en meilleur
/// effort : dans les tests widget sans plateforme `path_provider`, le magasin
/// fonctionne parfaitement en mémoire.
final documentChecklistStoreProvider = Provider<DocumentChecklistStore>((ref) {
  return DocumentChecklistStore();
});

final class DocumentChecklistStore {
  DocumentChecklistStore({Future<Directory> Function()? directoryLoader})
    : _directoryLoader = directoryLoader ?? getApplicationDocumentsDirectory;

  static const String _fileName = 'tonde_document_checklists.json';
  static const String _keyPrefix = 'service.';

  final Future<Directory> Function() _directoryLoader;
  final Map<String, Set<String>> _memory = <String, Set<String>>{};
  bool _loadedFromDisk = false;
  Future<void>? _loadingFuture;

  String _key(String serviceId) => '$_keyPrefix$serviceId';

  Future<void> _ensureLoaded() async {
    if (_loadedFromDisk) return;
    final ongoing = _loadingFuture;
    if (ongoing != null) return ongoing;
    final future = _readDisk();
    _loadingFuture = future;
    await future;
  }

  Future<void> _readDisk() async {
    try {
      final dir = await _directoryLoader();
      final file = File('${dir.path}${Platform.pathSeparator}$_fileName');
      if (file.existsSync()) {
        final decoded = json.decode(await file.readAsString());
        if (decoded is Map) {
          decoded.forEach((key, value) {
            if (key is String && value is List) {
              _memory
                  .putIfAbsent(key, () => <String>{})
                  .addAll(value.whereType<String>());
            }
          });
        }
      }
    } on Object {
      // Plateforme indisponible (tests widget) ou disque illisible : mémoire seule.
    } finally {
      _loadedFromDisk = true;
    }
  }

  Future<Set<String>> read(String serviceId) async {
    await _ensureLoaded();
    return Set<String>.unmodifiable(
      _memory[_key(serviceId)] ?? const <String>{},
    );
  }

  Future<Set<String>> setChecked(String serviceId, Set<String> checked) async {
    await _ensureLoaded();
    final immutableCopy = Set<String>.unmodifiable(checked);
    _memory[_key(serviceId)] = immutableCopy;
    await _writeDisk();
    return immutableCopy;
  }

  Future<void> _writeDisk() async {
    try {
      final dir = await _directoryLoader();
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$_fileName');
      final serializable = <String, List<String>>{
        for (final entry in _memory.entries) entry.key: entry.value.toList(),
      };
      await file.writeAsString(json.encode(serializable), flush: true);
    } on Object {
      // Pas de persistance possible : la mémoire de session reste juste.
    }
  }
}
