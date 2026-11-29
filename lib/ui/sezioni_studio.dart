import 'package:flutter/material.dart';

import '../services/azioni.dart';

// Sezioni operative: i comandi sono realmente collegati ai callback della
// dashboard. Le funzioni ancora non supportate non hanno pulsanti fittizi.
class SezioneStudio extends StatelessWidget {
  const SezioneStudio({
    super.key,
    required this.sezione,
    required this.titoloDispositivo,
    required this.dispositivoRilevato,
    required this.prodottiHid,
    required this.profilo,
    required this.profili,
    required this.sceltaProfilo,
    required this.creaProfilo,
    required this.rimuoviProfilo,
    required this.glass,
    required this.setGlass,
    required this.ringVisibile,
    required this.setRingVisibile,
    required this.accento,
    required this.setAccento,
    required this.scansione,
    required this.azioni,
    required this.eseguiAzione,
    required this.spostaAzione,
    required this.notifica,
  });

  final int sezione;
  final String titoloDispositivo;
  final bool dispositivoRilevato;
  final Set<String> prodottiHid;
  final String profilo;
  final List<String> profili;
  final ValueChanged<String> sceltaProfilo;
  final ValueChanged<String> creaProfilo;
  final ValueChanged<String> rimuoviProfilo;
  final bool glass;
  final ValueChanged<bool> setGlass;
  final bool ringVisibile;
  final ValueChanged<bool> setRingVisibile;
  final Color accento;
  final ValueChanged<Color> setAccento;
  final VoidCallback scansione;
  final List<AzioneRing> azioni;
  final ValueChanged<int> eseguiAzione;
  final ValueChanged<int> spostaAzione;
  final ValueChanged<String> notifica;

  static const blu = Color(0xFF0B285C);

  @override
  Widget build(BuildContext context) {
    switch (sezione) {
      case 1: return _azioni(context);
      case 2: return _profili(context);
      case 3: return _dispositivi();
      case 4: return _aspetto();
      case 5: return _impostazioni();
      default: return const SizedBox.shrink();
    }
  }

  Widget _titolo(String nome, String descrizione) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(nome, style: const TextStyle(
        fontSize: 29, fontWeight: FontWeight.w800, color: blu)),
      const SizedBox(height: 7),
      Text(descrizione, style: const TextStyle(
        fontSize: 15, color: Color(0xFF3B5687))),
      const SizedBox(height: 17),
    ],
  );

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .50),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white70),
    ),
    child: child,
  );

  Widget _azioni(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _titolo('Actions', 'Esegui le azioni o riordinalele nel menu radiale.'),
      Expanded(child: ListView.builder(
        itemCount: azioni.length,
        itemBuilder: (context, i) {
          final azione = azioni[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: _card(Row(children: [
              Icon(azione.icona, color: blu, size: 25),
              const SizedBox(width: 11),
              Expanded(child: Text(azione.titolo,
                style: const TextStyle(color: blu,
                  fontWeight: FontWeight.w700, fontSize: 16))),
              IconButton(
                tooltip: 'Sposta alla posizione successiva',
                onPressed: () => spostaAzione(i),
                icon: const Icon(Icons.swap_vert, color: blu)),
              FilledButton(
                onPressed: () => eseguiAzione(i),
                child: const Text('Esegui')),
            ])),
          );
        },
      )),
    ],
  );

  Widget _profili(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _titolo('Profiles', 'Salva e seleziona profili di lavoro personali.'),
      _card(Row(children: [
        const Icon(Icons.layers_outlined, color: blu),
        const SizedBox(width: 10),
        Expanded(child: Text('Profilo attivo: $profilo',
          style: const TextStyle(color: blu,
              fontWeight: FontWeight.bold))),
      ])),
      const SizedBox(height: 12),
      Expanded(child: ListView(children: [
        for (final nome in profili)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: _card(Row(children: [
              Radio<String>(
                value: nome,
                groupValue: profilo,
                onChanged: (v) { if (v != null) sceltaProfilo(v); }),
              Expanded(child: Text(nome,
                style: const TextStyle(color: blu, fontSize: 16))),
              if (nome != 'Predefinito')
                IconButton(onPressed: () => rimuoviProfilo(nome),
                  tooltip: 'Elimina profilo',
                  icon: const Icon(Icons.delete_outline, color: blu)),
            ])),
          ),
      ])),
      FilledButton.icon(
        onPressed: () async {
          final controller = TextEditingController();
          final nuovo = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Nuovo profilo'),
              content: TextField(
                controller: controller,
                autofocus: true,
                maxLength: 40,
                decoration: const InputDecoration(
                    labelText: 'Nome profilo'),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx),
                  child: const Text('Annulla')),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, controller.text),
                  child: const Text('Crea')),
              ],
            ),
          );
          controller.dispose();
          if (nuovo != null && nuovo.trim().isNotEmpty) {
            creaProfilo(nuovo.trim());
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Crea profilo'),
      ),
    ],
  );

  Widget _dispositivi() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _titolo('Devices', 'Verifica i dispositivi HID realmente riconosciuti.'),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titoloDispositivo,
          style: const TextStyle(color: blu, fontSize: 20,
              fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(dispositivoRilevato ? '● Rilevato in IOHIDDevice'
          : '● Mouse non rilevato', style: TextStyle(
          color: dispositivoRilevato
            ? const Color(0xFF16794D) : const Color(0xFF9C4058),
          fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('La selezione del catalogo non rappresenta una connessione.',
          style: TextStyle(color: blu)),
      ])),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: scansione,
        icon: const Icon(Icons.refresh),
        label: const Text('Rileva di nuovo'),
      ),
      const SizedBox(height: 16),
      const Text('Prodotti HID restituiti da macOS:',
        style: TextStyle(color: blu, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(child: ListView(children: [
        if (prodottiHid.isEmpty)
          const Text('Nessun nome HID disponibile oppure lettura non riuscita.',
            style: TextStyle(color: blu)),
        for (final nome in prodottiHid.toList()..sort())
          Padding(padding: const EdgeInsets.only(bottom: 4),
            child: Text('• $nome', style: const TextStyle(color: blu))),
      ])),
    ],
  );

  Widget _aspetto() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _titolo('Appearance', 'Personalizza la dashboard Liquid Glass.'),
      _card(SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Effetto vetro', style: TextStyle(color: blu)),
        subtitle: const Text('Sfocatura e trasparenze',
          style: TextStyle(color: blu)),
        value: glass,
        onChanged: setGlass,
      )),
      const SizedBox(height: 12),
      _card(SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Mostra Ring', style: TextStyle(color: blu)),
        value: ringVisibile,
        onChanged: setRingVisibile,
      )),
      const SizedBox(height: 18),
      const Text('Accento del Ring', style: TextStyle(
        color: blu, fontWeight: FontWeight.bold, fontSize: 18)),
      const SizedBox(height: 12),
      Row(children: [
        for (final c in const [
          Color(0xFF27D8FF), Color(0xFF9D6AFF),
          Color(0xFF3AD7B2), Color(0xFFFD7BB5),
        ])
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              onTap: () => setAccento(c),
              borderRadius: BorderRadius.circular(30),
              child: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accento == c ? Colors.white : Colors.transparent,
                    width: 4)),
                child: accento == c
                  ? const Icon(Icons.check, color: blu) : null,
              ),
            ),
          ),
      ]),
    ],
  );

  Widget _impostazioni() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _titolo('Settings', 'Opzioni effettive della versione Preview.'),
      _card(const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Scorciatoia globale', style: TextStyle(
            color: blu, fontSize: 18, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Text('Control + Option + G', style: TextStyle(color: blu)),
          SizedBox(height: 8),
          Text('Assegna la combinazione al pulsante del tuo mouse '
            'tramite Logitech Options o software equivalente.',
            style: TextStyle(color: blu)),
        ],
      )),
      const SizedBox(height: 14),
      _card(const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Permessi e limiti', style: TextStyle(
            color: blu, fontSize: 18, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Text('Il rilevamento usa IOHIDDevice su macOS. '
            'Lettura batteria, gesture globali e associazione '
            'Bluetooth automatica non sono disponibili in questa versione.',
            style: TextStyle(color: blu)),
        ],
      )),
      const SizedBox(height: 14),
      FilledButton.icon(
        onPressed: scansione,
        icon: const Icon(Icons.sync),
        label: const Text('Aggiorna elenco hardware'),
      ),
    ],
  );
}
