import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glassring/services/azioni.dart';
import 'package:glassring/ui/concept_dashboard.dart';

/// Test UI del Ring: i pulsanti sono settori, non semplici rettangoli.
/// Il test grafico finale dell'effetto Liquid Glass resta da fare su macOS.
void main() {
  testWidgets('Otto lenti indipendenti e otto azioni', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: RingUfficiale(
        diametro: 530,
        attivo: 0,
        azioni: azioniRing,
        accento: Colors.cyan,
        onSelezione: (_) {},
      ))),
    ));
    expect(find.byType(ClipPath), findsNWidgets(8));
    for (final azione in azioniRing) {
      expect(find.text(azione.titolo), findsOneWidget);
    }
  });

  testWidgets('Il centro non esegue azioni; la lente Code sì',
      (tester) async {
    final selezionate = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: RingUfficiale(
        diametro: 530,
        attivo: 0,
        azioni: azioniRing,
        accento: Colors.cyan,
        onSelezione: selezionate.add,
      ))),
    ));

    final origine = tester.getTopLeft(find.byType(RingUfficiale));
    await tester.tapAt(origine + const Offset(265, 265));
    expect(selezionate, isEmpty);

    await tester.tapAt(origine + const Offset(265, 95));
    expect(selezionate, [0]);
  });

  testWidgets('Hover cambia la preview centrale senza eseguire',
      (tester) async {
    final selezionate = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: RingUfficiale(
        diametro: 530,
        attivo: 0,
        azioni: azioniRing,
        accento: Colors.cyan,
        onSelezione: selezionate.add,
      ))),
    ));
    final origine = tester.getTopLeft(find.byType(RingUfficiale));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: origine + const Offset(265, 265));
    await mouse.moveTo(origine + const Offset(385, 145));
    await tester.pump(const Duration(milliseconds: 230));

    // Un'etichetta sul settore e una nella preview centrale.
    expect(find.text('Terminal'), findsNWidgets(2));
    expect(selezionate, isEmpty);
    await mouse.removePointer();
  });

  testWidgets('Riflesso dinamico: movimento e uscita non lanciano azioni',
      (tester) async {
    final eseguite = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: RingUfficiale(
        diametro: 530,
        attivo: 0,
        azioni: azioniRing,
        accento: Colors.cyan,
        onSelezione: eseguite.add,
      ))),
    ));

    final origine = tester.getTopLeft(find.byType(RingUfficiale));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: origine + const Offset(265, 265));
    await mouse.moveTo(origine + const Offset(385, 145));
    await tester.pump(const Duration(milliseconds: 125));
    await mouse.moveTo(origine + const Offset(409, 172));
    await tester.pump(const Duration(milliseconds: 230));
    expect(eseguite, isEmpty);
    expect(find.text('Terminal'), findsNWidgets(2));
    await mouse.moveTo(origine + const Offset(0, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('GlassRing'), findsOneWidget);
    await mouse.removePointer();
  });


  testWidgets('Overlay: lenti si aprono prima di consentire la selezione',
      (tester) async {
    final eseguite = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: RingUfficiale(
        diametro: 530,
        animateEntrance: true,
        attivo: 0,
        azioni: azioniRing,
        accento: Colors.cyan,
        onSelezione: eseguite.add,
      ))),
    ));

    final origine = tester.getTopLeft(find.byType(RingUfficiale));
    // La selezione durante l'animazione deve essere ignorata.
    await tester.tapAt(origine + const Offset(265, 95));
    expect(eseguite, isEmpty);
    await tester.pump(const Duration(milliseconds: 650));
    await tester.tapAt(origine + const Offset(265, 95));
    expect(eseguite, [0]);
  });

}
