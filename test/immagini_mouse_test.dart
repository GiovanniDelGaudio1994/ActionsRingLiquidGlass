import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Controllo offline: le immagini scontornate devono essere realmente
// incluse nel pacchetto Flutter, non dipendere da URL remoti.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Le quattro illustrazioni mouse sono negli asset offline', () async {
    const files = [
      'assets/devices/mx_master_2s.png',
      'assets/devices/mx_master_3s.png',
      'assets/devices/mx_anywhere_3.png',
      'assets/devices/mx_vertical.png',
    ];

    for (final file in files) {
      final dati = await rootBundle.load(file);
      expect(dati.lengthInBytes, greaterThan(100));
    }
  });
}
