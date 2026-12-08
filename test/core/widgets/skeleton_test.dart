import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tonde/core/widgets/skeleton.dart';

Widget _host(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('une liste squelette respire tant qu elle est affichee', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SkeletonList(count: 3)));

    expect(find.byType(SkeletonListTile), findsNWidgets(3));
    // L'animation tourne : l'opacité change d'une image à l'autre.
    final fade = find
        .descendant(
          of: find.byType(Skeleton),
          matching: find.byType(FadeTransition),
        )
        .first;
    final before = tester.widget<FadeTransition>(fade).opacity.value;
    await tester.pump(const Duration(milliseconds: 400));
    final after = tester.widget<FadeTransition>(fade).opacity.value;
    expect(after, isNot(before));
  });

  testWidgets('avec « reduire les animations », le squelette est fixe', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SkeletonTicketCard(), reduceMotion: true),
    );

    // Aucune animation en cours : la page se stabilise immédiatement.
    await tester.pumpAndSettle();
    final fade = find
        .descendant(
          of: find.byType(Skeleton),
          matching: find.byType(FadeTransition),
        )
        .first;
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
  });

  testWidgets('le squelette est muet pour le lecteur d ecran', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(const SkeletonCarousel()));

    expect(
      find.descendant(
        of: find.byType(Skeleton),
        matching: find.byType(ExcludeSemantics),
      ),
      findsWidgets,
    );
    semantics.dispose();
  });
}
