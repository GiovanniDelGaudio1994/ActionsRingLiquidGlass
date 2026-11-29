import 'dart:io';

/// Risultato del controllo hardware: mai confondere catalogo con connessione.
class StatoDispositivo {
  const StatoDispositivo({required this.nome, required this.rilevato});
  final String nome;
  final bool rilevato;
}

/// Interroga i dispositivi HID attualmente registrati nel sistema operativo.
/// IOHIDDevice mostra dispositivi attivi; non ricava falsi positivi dai modelli
/// inseriti nel catalogo. Non usa il VID Apple 05AC come prova del K304.
class RilevatoreDispositivi {
  static Future<Set<String>> nomiAttivi() async {
    if (!Platform.isMacOS) return <String>{};
    try {
      final risultato = await Process.run(
        '/usr/sbin/ioreg',
        ['-r', '-c', 'IOHIDDevice', '-l', '-w', '0'],
      ).timeout(const Duration(seconds: 7));
      if (risultato.exitCode != 0) return <String>{};

      final output = risultato.stdout.toString();
      final trovati = <String>{};
      // Analizziamo soltanto le proprietà "Product" dei nodi HID attivi:
      // non basta che il nome compaia in un elenco storico Bluetooth.
      final prodotto = RegExp(r'"Product"\s*=\s*"([^"]+)"');
      for (final match in prodotto.allMatches(output)) {
        final nome = match.group(1)?.trim();
        if (nome != null && nome.isNotEmpty) trovati.add(nome);
      }
      return trovati;
    } catch (_) {
      return <String>{};
    }
  }

  static bool corrisponde(String catalogo, Set<String> prodotti) {
    final richiesto = _normalizza(catalogo);
    final nomi = prodotti.map(_normalizza);
    // Evita confronti troppo vaghi come "Logitech" o "mouse":
    // i dispositivi devono avere il modello esplicito nel nome HID.
    if (richiesto.contains('mx master 2s')) {
      return nomi.any((v) => v.contains('mx master 2s'));
    }
    if (richiesto.contains('mx master 3s')) {
      return nomi.any((v) => v.contains('mx master 3s'));
    }
    if (richiesto.contains('mx master 4')) {
      return nomi.any((v) => v.contains('mx master 4'));
    }
    if (richiesto.contains('mx anywhere 3')) {
      return nomi.any((v) => v.contains('mx anywhere 3'));
    }
    if (richiesto.contains('mx vertical')) {
      return nomi.any((v) => v.contains('mx vertical'));
    }
    if (richiesto.contains('magic mouse')) {
      return nomi.any((v) => v.contains('magic mouse'));
    }
    if (richiesto.contains('k304')) {
      return nomi.any((v) => v.contains('k304'));
    }
    return false;
  }

  static String _normalizza(String testo) => testo
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();
}
