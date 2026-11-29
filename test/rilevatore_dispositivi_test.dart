import 'package:flutter_test/flutter_test.dart';
import 'package:glassring/services/rilevatore_dispositivi.dart';

void main() {
  test('MX Master 2S non rilevato con lista HID vuota', () {
    expect(RilevatoreDispositivi.corrisponde('MX Master 2S', {}), isFalse);
  });

  test('Non basta trovare un generico dispositivo Logitech', () {
    expect(RilevatoreDispositivi.corrisponde(
      'MX Master 2S', {'Logitech USB Receiver', 'Logitech Keyboard'}), isFalse);
  });

  test('MX Master 2S è riconosciuto soltanto con modello esplicito', () {
    expect(RilevatoreDispositivi.corrisponde(
      'MX Master 2S', {'Logitech MX Master 2S'}), isTrue);
  });

  test('Il VID Apple da solo non identifica il trackpad K304', () {
    expect(RilevatoreDispositivi.corrisponde(
      'Function Trackpad K304', {'Apple USB Receiver 05AC:0265'}), isFalse);
  });
}
