import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glassring/services/azioni.dart';
import 'package:glassring/ui/concept_dashboard.dart';

/// Test di regressione v0.3.5:
/// ogni icona del Ring deve avere sotto un settore vetroso indipendente.
/// Non sostituisce il controllo visivo sul renderer macOS.
void main() {
  testWidgets('Il Ring usa otto ClipPath e otto azioni', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: RingUfficiale(
              diametro: 530,
              attivo: 0,
              azioni: azioniRing,
              accento: Colors.cyan,
              onSelezione: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ClipPath), findsNWidgets(8));
    for (final azione in azioniRing) {
      expect(find.text(azione.titolo), findsOneWidget);
    }
  });
}
