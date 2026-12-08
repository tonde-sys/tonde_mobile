import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/app/theme/tonde_colors.dart';
import 'package:tonde/app/theme/tonde_radius.dart';
import 'package:tonde/features/tracking/domain/entities/queue_snapshot.dart';
import 'package:tonde/features/tracking/presentation/widgets/queue_status_badge.dart';

/// Lot D0 — jetons sémantiques.
///
/// Les couleurs d'état étaient recopiées en dur dans une douzaine de
/// fichiers : deux verts coexistaient déjà (badge émeraude vs `Colors.green`
/// de Material) et corriger une teinte exigeait de chasser les copies une par
/// une. Ce test verrouille la source unique : plus aucun littéral hexadécimal
/// dans `lib/features`, et le badge lit `TondeColors`.
void main() {
  Set<String> dartFilesIn(String dir) {
    final files = <String>{};
    for (final entity in Directory(dir).listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        files.add(entity.path);
      }
    }
    return files;
  }

  group('garde-fou : plus de couleurs recopiées', () {
    test('aucun littéral hexadécimal dans lib/features', () {
      final offenders = <String>[];
      for (final path in dartFilesIn('lib/features')) {
        final content = File(path).readAsStringSync();
        // Color(0xFF…) / const Color(0x…) : la dérive que D0 vient d'arrêter.
        if (RegExp(r'Color\(0x').hasMatch(content)) {
          offenders.add(path);
        }
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'Ces fichiers portent des couleurs en dur au lieu de '
            'TondeColors : $offenders',
      );
    });

    test('pas de couleur d\'état Material brute dans lib/features', () {
      // Colors.transparent/white/black restent admis : ce ne sont pas des
      // couleurs d'état, la transparence et le QR en ont besoin.
      final banned = RegExp(
        r'Colors\.(green|red|amber|grey|orange|pink|lime|teal|indigo)',
      );
      final offenders = <String>[];
      for (final path in dartFilesIn('lib/features')) {
        if (banned.hasMatch(File(path).readAsStringSync())) {
          offenders.add(path);
        }
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'Utilise TondeColors à la place de Colors.<état> : $offenders',
      );
    });
  });

  group('TondeColors', () {
    test('les cinq statuts de file ont des couleurs distinctes', () {
      final colors = {
        TondeColors.warning,
        TondeColors.danger,
        TondeColors.success,
        TondeColors.absent,
        TondeColors.neutral,
      };
      expect(colors.length, 5, reason: 'deux statuts partageraient une teinte');
    });

    test('l\'étoile du feedback reste hors des statuts', () {
      expect(
        TondeColors.star,
        isNot(anyOf([
          TondeColors.warning,
          TondeColors.danger,
          TondeColors.success,
          TondeColors.absent,
          TondeColors.neutral,
        ])),
      );
    });

    test('chaque paire clair/sombre diffère (lisibilité)', () {
      final pairs = <String, Color Function(Brightness)>{
        'pendingBackground': TondeColors.pendingBackground,
        'pendingForeground': TondeColors.pendingForeground,
        'openBackground': TondeColors.openBackground,
        'openForeground': TondeColors.openForeground,
        'closedBackground': TondeColors.closedBackground,
        'closedForeground': TondeColors.closedForeground,
      };
      for (final entry in pairs.entries) {
        expect(
          entry.value(Brightness.light),
          isNot(entry.value(Brightness.dark)),
          reason: '${entry.key} serait illisible sur un des deux thèmes',
        );
      }
    });
  });

  group('TondeRadius', () {
    test('l\'échelle est strictement croissante jusqu\'au comprimé', () {
      expect(TondeRadius.sm, lessThan(TondeRadius.md));
      expect(TondeRadius.md, lessThan(TondeRadius.lg));
      expect(TondeRadius.lg, lessThan(TondeRadius.xl));
      expect(TondeRadius.xl, lessThan(TondeRadius.xxl));
      expect(TondeRadius.xxl, lessThan(TondeRadius.pill));
    });
  });

  group('QueueStatusBadge.colorFor', () {
    test('puise dans les jetons, pas dans des littéraux', () {
      expect(
        QueueStatusBadge.colorFor(QueueStatus.waiting),
        TondeColors.warning,
      );
      expect(QueueStatusBadge.colorFor(QueueStatus.called), TondeColors.danger);
      expect(
        QueueStatusBadge.colorFor(QueueStatus.inService),
        TondeColors.success,
      );
      expect(QueueStatusBadge.colorFor(QueueStatus.absent), TondeColors.absent);
      expect(QueueStatusBadge.colorFor(QueueStatus.done), TondeColors.neutral);
    });
  });
}
