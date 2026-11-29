import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/azioni.dart';
import '../services/rilevatore_dispositivi.dart';
import 'sezioni_studio.dart';

// GlassRing Studio — interfaccia ufficiale in Flutter.
// Il riferimento visivo è assets/glassring-official-concept.jpg.
// Tutti i pulsanti principali sono widget reali, non un'immagine cliccabile.

const _inchiostro = Color(0xFF061A50);
const _azzurro = Color(0xFF28DBFF);
const _violetto = Color(0xFFB46BFF);

// Griglia del concept (coordinate virtuali; FittedBox conserva i rapporti).
// Il Ring e la fascia dispositivi rimangono separati senza sovrapposizioni.
const double kLarghezzaCanvas = 1585;
const double kAltezzaCanvas = 992;
const double kRingSize = 554;
const double kRingLeft = 83;
const double kRingTop = 123;
const double kPannelloLeft = 732;
const double kPannelloTop = 82;
const double kPannelloWidth = 797;
const double kPannelloHeight = 649;
const double kScaffaleLeft = 44;
const double kScaffaleTop = 785;
const double kScaffaleWidth = 1495;
const double kScaffaleHeight = 161;

class ConceptDashboard extends StatefulWidget {
  const ConceptDashboard({super.key});

  @override
  State<ConceptDashboard> createState() => _StatoConceptDashboard();
}

class _StatoConceptDashboard extends State<ConceptDashboard> {
  final HotKey _hotkey = HotKey(
    key: PhysicalKeyboardKey.keyG,
    modifiers: [HotKeyModifier.control, HotKeyModifier.alt],
    scope: HotKeyScope.system,
  );

  bool _visibile = true;
  bool _modalitaOverlay = false;
  bool _overlayInTransizione = false;
  bool _dashboardEraVisibile = true;
  Rect? _dimensioniDashboard;
  static const _canaleFinestra = MethodChannel('glassring/window');
  static const _diametroOverlay = 640.0;
  final GlobalKey<_StatoRingUfficiale> _chiaveRingOverlay =
      GlobalKey<_StatoRingUfficiale>();

  bool _vetro = true;
  bool _hotkeyAttiva = false;
  bool _hardwareInLettura = true;
  Set<String> _prodottiHid = <String>{};
  Timer? _timerHardware;
  Color _accento = const Color(0xFF27D8FF);
  final List<AzioneRing> _azioniPersonalizzate = [...azioniRing];
  final List<String> _profili = ['Predefinito'];
  String _profilo = 'Predefinito';
  int _azione = 0;
  int _dispositivo = 0;
  int _inizioCatalogo = 0;
  int _sezione = 0;
  String _messaggio = 'Scorciatoia: Control + Option + G';

  @override
  void initState() {
    super.initState();
    _registraHotkey();
    _caricaPreferenze();
    _scansionaHardware();
    _timerHardware = Timer.periodic(const Duration(seconds: 8), (_) {
      _scansionaHardware();
    });
  }

  /// Logitech Options può assegnare Ctrl+Alt+G a un pulsante del mouse.
  /// Il rilevamento diretto dei pulsanti HID non è ancora implementato.
  Future<void> _registraHotkey() async {
    try {
      await hotKeyManager.register(_hotkey, keyDownHandler: (_) async {
        await _commutaActionRing();
      });
      if (mounted) setState(() => _hotkeyAttiva = true);
    } catch (errore) {
      if (mounted) {
        setState(() => _messaggio = 'Hotkey non registrata: ' +
            errore.toString());
      }
    }
  }

  /// Il clic centrale del mouse viene assegnato alla scorciatoia globale
  /// Ctrl+Option+G tramite Logitech Options+; non leggiamo il tasto HID grezzo.
  /// La finestra si trasforma temporaneamente in un overlay circolare.
  Future<void> _commutaActionRing() async {
    if (_overlayInTransizione || !mounted) return;
    if (_modalitaOverlay) {
      await _chiudiActionRing();
      return;
    }
    _overlayInTransizione = true;
    try {
      _dashboardEraVisibile = await windowManager.isVisible();
      _dimensioniDashboard = await windowManager.getBounds();
      await windowManager.hide();
      // Il progetto Xcode attuale imposta una dimensione minima 1100×730.
      // Abbassiamola prima di chiedere una finestra compatta.
      await windowManager.setMinimumSize(const Size(420, 420));
      await windowManager.setResizable(false);
      await windowManager.setTitleBarStyle(
          TitleBarStyle.hidden, windowButtonVisibility: false);
      await windowManager.setAsFrameless();
      await windowManager.setBackgroundColor(Colors.transparent);
      await windowManager.setHasShadow(false);
      await windowManager.setAlwaysOnTop(true);

      if (Platform.isMacOS) {
        try {
          await _canaleFinestra.invokeMethod<void>('mostraOverlay');
        } on MissingPluginException {
          // Anteprima Flutter priva della modifica Swift: il plugin
          // window_manager prova comunque a rendere trasparente la finestra.
        }
      }
      await windowManager.setSize(
          const Size(_diametroOverlay, _diametroOverlay));
      await windowManager.center();
      if (!mounted) return;
      setState(() => _modalitaOverlay = true);
      await windowManager.show();
      await windowManager.focus();
    } catch (errore) {
      if (mounted) {
        setState(() => _messaggio = 'Overlay non disponibile: $errore');
      }
      await _ripristinaFinestra();
    } finally {
      _overlayInTransizione = false;
    }
  }

  /// Ripristina la dashboard normale senza perdere profili o preferenze.
  Future<void> _ripristinaFinestra() async {
    await windowManager.hide();
    if (Platform.isMacOS) {
      try {
        await _canaleFinestra.invokeMethod<void>('mostraDashboard');
      } on MissingPluginException {
        // Fallback per vecchie cartelle macos/ non aggiornate.
      }
    }
    await windowManager.setAlwaysOnTop(false);
    await windowManager.setBackgroundColor(const Color(0xFF17489E));
    await windowManager.setHasShadow(true);
    await windowManager.setTitleBarStyle(
        TitleBarStyle.normal, windowButtonVisibility: true);
    await windowManager.setResizable(true);
    await windowManager.setMinimumSize(const Size(1100, 730));
    if (_dimensioniDashboard != null) {
      await windowManager.setBounds(_dimensioniDashboard!);
    }
    if (mounted) setState(() => _modalitaOverlay = false);
    await WidgetsBinding.instance.endOfFrame;
    if (_dashboardEraVisibile) {
      await windowManager.show();
    }
  }

  Future<void> _chiudiActionRing() async {
    if (_overlayInTransizione || !_modalitaOverlay) return;
    _overlayInTransizione = true;
    try {
      // Aspetta la chiusura delle otto lenti prima di nascondere la finestra.
      // Con Reduced Motion il controller termina immediatamente.
      await _chiaveRingOverlay.currentState?.animaChiusura();
      await _ripristinaFinestra();
    } catch (errore) {
      if (mounted) {
        setState(() => _messaggio = 'Errore ripristino: $errore');
      }
    } finally {
      _overlayInTransizione = false;
    }
  }

  Future<void> _apriDashboardDaRing() async {
    _dashboardEraVisibile = true;
    await _chiudiActionRing();
  }

  Future<void> _selezionaDaOverlay(int indice) async {
    // Chiudiamo la finestra fluttuante prima di avviare Finder/Terminale.
    // Così il comando esterno non rimane coperto dal nostro Action Ring.
    await _chiudiActionRing();
    await _esegui(indice);
  }

  @override
  void dispose() {
    _timerHardware?.cancel();
    if (_hotkeyAttiva) hotKeyManager.unregister(_hotkey);
    super.dispose();
  }

  Future<void> _scansionaHardware() async {
    final prodotti = await RilevatoreDispositivi.nomiAttivi();
    if (mounted) {
      setState(() {
        _hardwareInLettura = false;
        _prodottiHid = prodotti;
      });
    }
  }

  bool _dispositivoConnesso(int indice) =>
      !_hardwareInLettura &&
      RilevatoreDispositivi.corrisponde(
        dispositiviCatalogo[indice].nome, _prodottiHid);

  /// Ogni profilo conserva un ordinamento indipendente degli otto spicchi.
  List<AzioneRing> _ordineDaIds(List<String>? ids) {
    final result = [...azioniRing];
    if (ids != null && ids.length == result.length &&
        ids.toSet().length == result.length &&
        ids.every((id) => result.any((azione) => azione.id == id))) {
      result.sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
    }
    return result;
  }

  Future<void> _caricaPreferenze() async {
    final prefs = await SharedPreferences.getInstance();
    final salvati = prefs.getStringList('glassring_profili') ?? <String>[];
    final nomi = <String>['Predefinito',
      ...salvati.where((nome) => nome != 'Predefinito')];
    final nomeSalvato = prefs.getString('glassring_profilo') ?? 'Predefinito';
    final attivo = nomi.contains(nomeSalvato) ? nomeSalvato : 'Predefinito';
    final ids = prefs.getStringList('glassring_ordine_$attivo') ??
      (attivo == 'Predefinito'
        ? prefs.getStringList('glassring_ordine_azioni') : null);
    if (!mounted) return;
    setState(() {
      _vetro = prefs.getBool('glassring_vetro') ?? true;
      _visibile = prefs.getBool('glassring_visibile') ?? true;
      _accento = Color(prefs.getInt('glassring_accento') ?? 0xFF27D8FF);
      _azioniPersonalizzate..clear()..addAll(_ordineDaIds(ids));
      _profili..clear()..addAll(nomi);
      _profilo = attivo;
    });
  }

  Future<void> _salvaPreferenze() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('glassring_vetro', _vetro);
    await prefs.setBool('glassring_visibile', _visibile);
    await prefs.setInt('glassring_accento', _accento.toARGB32());
    await prefs.setStringList('glassring_ordine_$_profilo',
        _azioniPersonalizzate.map((a) => a.id).toList());
    await prefs.setStringList('glassring_profili', _profili);
    await prefs.setString('glassring_profilo', _profilo);
  }

  Future<void> _impostaProfilo(String nome) async {
    if (!_profili.contains(nome)) return;
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList('glassring_ordine_$nome') ??
      (nome == 'Predefinito'
        ? prefs.getStringList('glassring_ordine_azioni') : null);
    if (!mounted) return;
    setState(() {
      _profilo = nome;
      _azioniPersonalizzate..clear()..addAll(_ordineDaIds(ids));
      _messaggio = 'Profilo $nome attivato.';
    });
    await _salvaPreferenze();
  }

  void _creaProfilo(String nome) {
    if (_profili.any((x) => x.toLowerCase() == nome.toLowerCase())) {
      setState(() => _messaggio = 'Profilo già esistente.');
      return;
    }
    setState(() {
      _profili.add(nome);
      _profilo = nome;
      // Un nuovo profilo parte con l'ordine originale.
      _azioniPersonalizzate..clear()..addAll(azioniRing);
      _messaggio = 'Profilo $nome creato.';
    });
    _salvaPreferenze();
  }

  void _rimuoviProfilo(String nome) {
    if (nome == 'Predefinito') return;
    setState(() {
      _profili.remove(nome);
      if (_profilo == nome) {
        _profilo = 'Predefinito';
        _azioniPersonalizzate..clear()..addAll(azioniRing);
      }
    });
    // Rimuovere il nome dal catalogo rende il profilo inaccessibile;
    // la pulizia della vecchia chiave viene eseguita separatamente.
    SharedPreferences.getInstance().then((prefs) async {
      await prefs.remove('glassring_ordine_$nome');
      await _salvaPreferenze();
    });
  }

  void _spostaAzione(int indice) {
    setState(() {
      final prossima = (indice + 1) % _azioniPersonalizzate.length;
      final corrente = _azioniPersonalizzate[indice];
      _azioniPersonalizzate[indice] = _azioniPersonalizzate[prossima];
      _azioniPersonalizzate[prossima] = corrente;
    });
    _salvaPreferenze();
  }

  Future<void> _esegui(int indice) async {
    final azione = _azioniPersonalizzate[indice];
    setState(() {
      _azione = indice;
      _messaggio = 'Esecuzione di ' + azione.titolo + '…';
    });
    final risposta = await EsecutoreAzioni.esegui(azione);
    if (mounted) setState(() => _messaggio = risposta);
  }

  void _scegliDispositivo(int indice) {
    setState(() {
      _dispositivo = indice;
      _messaggio = dispositiviCatalogo[indice].nome +
          ': ' + (_dispositivoConnesso(indice)
              ? 'rilevato nel sistema.' : 'mouse non rilevato.');
    });
  }

  void _spostaCatalogo(int delta) {
    setState(() {
      _inizioCatalogo = (_inizioCatalogo + delta)
          .clamp(0, dispositiviCatalogo.length - 4);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Il concept è stato progettato su una tavola 1585×992.
    // FittedBox conserva le proporzioni senza spostare gli spicchi del Ring.
    // Le dimensioni della finestra nativa restano modificabili.
    if (_modalitaOverlay) return _costruisciActionRingFluttuante();

    return Scaffold(
      backgroundColor: const Color(0xFF173FAF),
      body: LayoutBuilder(builder: (context, vincoli) {
        return Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: kLarghezzaCanvas,
              height: kAltezzaCanvas,
              child: Stack(children: [
                const Positioned.fill(child: CustomPaint(
                    painter: _SfondoLiquidGlass())),
                Positioned(
                  top: 12, right: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _testo(
                        _hotkeyAttiva
                            ? '● Ctrl + Option + G attiva'
                            : '● Hotkey non disponibile',
                        14,
                        Colors.white,
                      ),
                      const SizedBox(width: 16),
                      TextButton.icon(
                        onPressed: () async {
                          // Nasconde soltanto la dashboard: il processo e la
                          // scorciatoia globale restano disponibili.
                          await windowManager.hide();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor:
                              Colors.white.withValues(alpha: .15),
                        ),
                        icon: const Icon(Icons.visibility_off_outlined,
                            size: 17),
                        label: const Text('Modalità discreta'),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: kRingLeft, top: kRingTop,
                  child: _visibile
                      ? RingUfficiale(
                          diametro: kRingSize,
                          attivo: _azione,
                          azioni: _azioniPersonalizzate,
                          accento: _accento,
                          onSelezione: _esegui,
                        )
                      : SizedBox(
                          width: kRingSize, height: kRingSize,
                          child: Center(child: _testo(
                            'Premi Ctrl + Alt + G per aprire GlassRing',
                            18, Colors.white,
                          )),
                        ),
                ),
                Positioned(
                  left: kPannelloLeft, top: kPannelloTop,
                  width: kPannelloWidth, height: kPannelloHeight,
                  child: _pannelloStudio(),
                ),
                Positioned(
                  left: kScaffaleLeft, top: kScaffaleTop,
                  width: kScaffaleWidth, height: kScaffaleHeight,
                  child: _scaffaleDispositivi(),
                ),
              ]),
            ),
          ),
        );
      }),
    );
  }


  /// Finestra compatta, trasparente e sempre in primo piano.
  /// Questo è il vero Action Ring: nessuna dashboard viene disegnata qui.
  Widget _costruisciActionRingFluttuante() {
    return Material(
      type: MaterialType.transparency,
      child: Focus(
        autofocus: true,
        onKeyEvent: (node, evento) {
          if (evento is KeyDownEvent &&
              evento.logicalKey == LogicalKeyboardKey.escape) {
            _chiudiActionRing();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: SizedBox.expand(
          child: Center(
            child: SizedBox(
                width: 555, height: 555,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: RingUfficiale(
                        key: _chiaveRingOverlay,
                        animateEntrance: true,
                        diametro: 555,
                        attivo: _azione,
                        azioni: _azioniPersonalizzate,
                        accento: _accento,
                        onSelezione: _selezionaDaOverlay,
                      ),
                    ),
                    Positioned(
                      bottom: 4,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: _apriDashboardDaRing,
                            icon: const Icon(Icons.tune_rounded, size: 15),
                            label: const Text('Dashboard'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: const Color(0x99314A9D),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            onPressed: _chiudiActionRing,
                            tooltip: 'Chiudi Action Ring',
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ),
        ),
      ),
    );
  }

  Widget _pannelloStudio() => _pannelloVetro(
    raggio: 32,
    opacita: _vetro ? .24 : .70,
    child: Row(children: [
      SizedBox(width: 198, child: _barraLaterale()),
      Expanded(child: Container(
        padding: const EdgeInsets.fromLTRB(22, 18, 20, 17),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .09),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(34),
            bottomRight: Radius.circular(34),
          ),
        ),
        child: _sezione == 0
          ? _contenutoDashboard()
          : SezioneStudio(
              sezione: _sezione,
              titoloDispositivo: dispositiviCatalogo[_dispositivo].nome,
              dispositivoRilevato: _dispositivoConnesso(_dispositivo),
              prodottiHid: _prodottiHid,
              profilo: _profilo,
              profili: _profili,
              sceltaProfilo: _impostaProfilo,
              creaProfilo: _creaProfilo,
              rimuoviProfilo: _rimuoviProfilo,
              glass: _vetro,
              setGlass: (v) { setState(() => _vetro = v); _salvaPreferenze(); },
              ringVisibile: _visibile,
              setRingVisibile: (v) {
                setState(() => _visibile = v); _salvaPreferenze();
              },
              accento: _accento,
              setAccento: (v) { setState(() => _accento = v); _salvaPreferenze(); },
              scansione: _scansionaHardware,
              azioni: _azioniPersonalizzate,
              eseguiAzione: _esegui,
              spostaAzione: _spostaAzione,
              notifica: (msg) => setState(() => _messaggio = msg),
            ),
      )),
    ]),
  );


  Widget _contenutoDashboard() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _testo('GlassRing Studio', 30, _inchiostro, FontWeight.w800),
          const SizedBox(height: 2),
          _testo('Universal Actions for Your Desktop',
              16, const Color(0xFF355181)),
          const SizedBox(height: 18),
          SizedBox(height: 235, child: _schedaMouse()),
          const SizedBox(height: 16),
          SizedBox(height: 79, child: _rigaImpostazione(
            Icons.blur_circular, 'Liquid Glass',
            'Interfaccia traslucida e moderna',
            trailing: Switch(
              value: _vetro,
              onChanged: (value) {
                setState(() => _vetro = value);
                _salvaPreferenze();
              },
              activeThumbColor: const Color(0xFF1679FF),
            ),
          )),
          const SizedBox(height: 10),
          SizedBox(height: 75, child: _rigaImpostazione(
            Icons.hub_outlined, 'Radial Layout',
            '8 azioni · Menu circolare nella dashboard',
            trailing: const Icon(Icons.chevron_right,
                color: Color(0xFF42649A)),
            onTap: () {
              setState(() => _visibile = !_visibile);
              _salvaPreferenze();
            },
          )),
          const SizedBox(height: 10),
          SizedBox(height: 75, child: _rigaImpostazione(
            Icons.layers_outlined, 'Profiles',
            'Profilo attivo: $_profilo',
            trailing: const Icon(Icons.chevron_right,
                color: Color(0xFF42649A)),
            onTap: () => setState(() => _sezione = 2),
          )),
          const Spacer(),
          Text(_messaggio, maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF254879), fontSize: 11)),
        ]);

  Widget _barraLaterale() {
    const titoli = [
      'Dashboard', 'Actions', 'Profiles', 'Devices',
      'Appearance', 'Settings',
    ];
    const icone = [
      Icons.home_outlined, Icons.grid_view_rounded,
      Icons.layers_outlined, Icons.mouse_outlined,
      Icons.palette_outlined, Icons.settings_outlined,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(11, 105, 7, 16),
      child: Column(children: [
        for (var i = 0; i < titoli.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Material(
              color: _sezione == i
                  ? Colors.white.withValues(alpha: .47)
                  : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  setState(() {
                    _sezione = i;
                    _messaggio = i == 0 ? 'Dashboard principale.'
                      : 'Sezione ' + titoli[i] + ' aperta.';
                  });
                },
                child: SizedBox(height: 47, child: Row(children: [
                  const SizedBox(width: 15),
                  Icon(icone[i], color: const Color(0xFF284B8C), size: 25),
                  const SizedBox(width: 12),
                  _testo(titoli[i], 15, _inchiostro,
                    _sezione == i ? FontWeight.w700 : FontWeight.w500),
                ])),
              ),
            ),
          ),
        const Spacer(),
        Row(children: [
          Container(width: 13, height: 13, decoration:
            const BoxDecoration(
              color: Color(0xFF25E995), shape: BoxShape.circle)),
          const SizedBox(width: 7),
          _testo('GlassRing v0.4.2', 12, _inchiostro,
              FontWeight.w700),
        ]),
        const SizedBox(height: 4),
        _testo('macOS · Windows · Linux (roadmap)',
            10, const Color(0xFF365887)),
      ]),
    );
  }

  Widget _schedaMouse() {
    final dispositivo = dispositiviCatalogo[_dispositivo];
    return _riquadroInterno(
      Row(children: [
        SizedBox(
          width: 215, height: 215,
          child: Center(
            child: ConceptMouse(
              dispositivo: dispositivo, width: 190, height: 208,
            ),
          ),
        ),
        Expanded(child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _testo(dispositivo.nome.startsWith('MX')
                  ? 'Logitech ' + dispositivo.nome
                  : dispositivo.nome, 21, _inchiostro, FontWeight.w800),
              const SizedBox(height: 10),
              Row(children: [
                Container(width: 10, height: 10,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFBF47), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                _testo(_hardwareInLettura ? 'Verifica hardware…'
                    : _dispositivoConnesso(_dispositivo) ? 'Mouse rilevato'
                    : 'Mouse non rilevato',
                  12, const Color(0xFF25416C)),
              ]),
              const SizedBox(height: 9),
              _testo('Batteria: non disponibile',
                12, const Color(0xFF365683)),
              const Divider(height: 26, color: Color(0x663E6CA8)),
              _testo('Trigger', 17, _inchiostro, FontWeight.w800),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: Colors.white.withValues(alpha: .37),
                  border: Border.all(color: Colors.white70),
                ),
                child: Row(children: [
                  const Icon(Icons.mouse_outlined,
                    color: Color(0xFF27477D), size: 19),
                  const SizedBox(width: 7),
                  Expanded(child: _testo(
                    'Ctrl + Option + G · Tasto configurabile',
                    11, _inchiostro,
                  )),
                  const Icon(Icons.keyboard_arrow_down,
                      color: Color(0xFF27477D)),
                ]),
              ),
            ],
          ),
        )),
      ]),
    );
  }

  Widget _rigaImpostazione(
    IconData icona, String titolo, String sottotitolo, {
    Widget? trailing, VoidCallback? onTap,
  }) {
    final contenuto = Row(children: [
      Container(
        height: 56, width: 71,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          color: const Color(0xFFA1BDF9).withValues(alpha: .39),
          border: Border.all(color: Colors.white70),
        ),
        child: Icon(icona, size: 32, color: const Color(0xFF4556A3)),
      ),
      const SizedBox(width: 17),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _testo(titolo, 20, _inchiostro, FontWeight.w800),
          _testo(sottotitolo, 13, _inchiostro),
        ],
      )),
      if (trailing != null) trailing,
      const SizedBox(width: 4),
    ]);
    return _riquadroInterno(
      onTap == null ? contenuto
          : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(20),
              child: contenuto),
      padding: const EdgeInsets.fromLTRB(14, 7, 10, 7),
    );
  }

  Widget _scaffaleDispositivi() {
    return _pannelloVetro(
      raggio: 32, opacita: _vetro ? .25 : .60,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
        child: Row(children: [
          SizedBox(width: 252, child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _testo('Dispositivi Compatibili', 20,
                  Colors.white, FontWeight.w800),
              const SizedBox(height: 9),
              _testo('Seleziona e personalizza\nil tuo mouse',
                  15, Colors.white),
            ],
          )),
          _freccia(Icons.chevron_left, () => _spostaCatalogo(-1)),
          const SizedBox(width: 10),
          for (var offset = 0; offset < 4; offset++) ...[
            Expanded(child: _schedaScaffale(_inizioCatalogo + offset)),
            const SizedBox(width: 13),
          ],
          _freccia(Icons.chevron_right, () => _spostaCatalogo(1)),
        ]),
      ),
    );
  }

  Widget _freccia(IconData icona, VoidCallback callback) => Material(
    color: Colors.white.withValues(alpha: .22),
    shape: const CircleBorder(),
    child: IconButton(
      onPressed: callback,
      icon: Icon(icona, color: const Color(0xFF2653AE)),
      tooltip: icona == Icons.chevron_left
        ? 'Dispositivi precedenti' : 'Altri dispositivi',
    ),
  );

  Widget _schedaScaffale(int indice) {
    final modello = dispositiviCatalogo[indice];
    final selezionato = indice == _dispositivo;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _scegliDispositivo(indice),
        borderRadius: BorderRadius.circular(25),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selezionato
                  ? [
                      const Color(0xFFBAE9FF).withValues(alpha: .53),
                      const Color(0xFF52B1EF).withValues(alpha: .32),
                    ]
                  : [
                      Colors.white.withValues(alpha: .25),
                      const Color(0xFF86ABED).withValues(alpha: .21),
                    ],
            ),
            border: Border.all(
              color: selezionato
                  ? const Color(0xFF8CF4FF) : Colors.white60,
              width: selezionato ? 2.2 : 1.2,
            ),
            boxShadow: [
              if (selezionato) BoxShadow(
                color: _azzurro.withValues(alpha: .46), blurRadius: 22),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Row(children: [
            SizedBox(width: 78, height: 104,
              child: ConceptMouse(dispositivo: modello,
                width: 76, height: 100)),
            const SizedBox(width: 4),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _testo(modello.nome, 14, Colors.white, FontWeight.w800),
                const SizedBox(height: 7),
                _testo(_dispositivoConnesso(indice)
                    ? '● Rilevato' : '○ Non rilevato', 12, Colors.white),
              ],
            )),
          ]),
        ),
      ),
    );
  }

  Widget _pannelloVetro({
    required Widget child,
    required double raggio,
    required double opacita,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(raggio),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: _vetro ? 25 : 0,
            sigmaY: _vetro ? 25 : 0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(raggio),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _vetro
                  ? [
                      const Color(0xFFE9ECFF).withValues(alpha: opacita + .17),
                      const Color(0xFFB1CDFF).withValues(alpha: opacita + .05),
                      const Color(0xFF75BFF5).withValues(alpha: opacita),
                    ]
                  : [
                      const Color(0xFFC8DAF8).withValues(alpha: opacita),
                      const Color(0xFF86AFEA).withValues(alpha: opacita),
                    ],
            ),
            border: Border.all(
                color: Colors.white.withValues(alpha: .83), width: 1.6),
            boxShadow: [
              BoxShadow(
                color: _azzurro.withValues(alpha: .27),
                blurRadius: 40,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: const Color(0xFFAF80FF).withValues(alpha: .14),
                blurRadius: 25,
                offset: const Offset(-7, 7),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _riquadroInterno(Widget child, {
    EdgeInsets padding = const EdgeInsets.all(12),
  }) => Container(
    padding: padding,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        colors: [
          Colors.white.withValues(alpha: .65),
          const Color(0xFFCAE0FF).withValues(alpha: .43),
        ],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: .88),
          width: 1.4),
    ),
    child: child,
  );
}

/// Ruota a otto SPICCHI, non otto cerchi.
/// Il disegno è separato dai target GestureDetector affinché il click resti
/// un evento Flutter testabile e non dipenda dai pixel dell'immagine.
/// Ring in vetro 3D con input basato sui settori reali, non su aree rettangolari.
/// Hover, pressione e scelta sono indipendenti; il mouse non attiva
/// accidentalmente uno spicchio vicino né il centro del menu.
class RingUfficiale extends StatefulWidget {
  const RingUfficiale({
    super.key,
    required this.diametro,
    required this.attivo,
    required this.azioni,
    required this.accento,
    required this.onSelezione,
    this.animateEntrance = false,
  });

  /// Solo l'overlay animato usa l'entrata/uscita cinematografica.
  /// Dashboard e test possono mostrare il Ring già aperto.
  final bool animateEntrance;
  final double diametro;
  final int attivo;
  final List<AzioneRing> azioni;
  final Color accento;
  final ValueChanged<int> onSelezione;

  @override
  State<RingUfficiale> createState() => _StatoRingUfficiale();
}

class _StatoRingUfficiale extends State<RingUfficiale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animazioneLenti;

  @override
  void initState() {
    super.initState();
    _animazioneLenti = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      reverseDuration: const Duration(milliseconds: 320),
      value: widget.animateEntrance ? 0 : 1,
    );
    if (widget.animateEntrance) {
      _animazioneLenti.forward();
    }
  }

  Future<void> animaChiusura() async {
    if (!mounted || !widget.animateEntrance) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _animazioneLenti.value = 0;
      return;
    }
    try {
      await _animazioneLenti.reverse().orCancel;
    } on TickerCanceled {
      // La finestra è stata smontata durante la chiusura.
    }
  }

  @override
  void dispose() {
    _animazioneLenti.dispose();
    super.dispose();
  }

  /// Frazione di apertura di ciascuna lente, sfalsata di 45 ms circa.
  double _progressoSettore(int indice) {
    if (!widget.animateEntrance || MediaQuery.disableAnimationsOf(context)) {
      return 1;
    }
    final progresso = ((_animazioneLenti.value - indice * .075) / .475)
        .clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(progresso);
  }

  int? _sorvolato;
  int? _premuto;
  Offset? _posizioneLuce;

  // Movimento campionato: riduce i rebuild senza rendere scattoso il riflesso.
  static const double _sogliaLuce = 7.0;

  /// Identifica un settore usando angolo + distanza dal centro.
  /// I gap angolari, il foro centrale e l'area esterna non sono cliccabili.
  int? _indiceDaPunto(Offset posizione) {
    final centro = widget.diametro / 2;
    final delta = posizione - Offset(centro, centro);
    final distanza = delta.distance;
    if (distanza < widget.diametro * .187 ||
        distanza > widget.diametro * .48) return null;

    const passo = math.pi / 4;
    final angolo = (math.atan2(delta.dy, delta.dx) +
        math.pi / 2 + passo / 2 + 2 * math.pi) % (2 * math.pi);
    final settore = (angolo / passo).floor() % 8;
    final angoloLocale = angolo - settore * passo;
    const margine = .028;
    if (angoloLocale < margine || angoloLocale > passo - margine) {
      return null;
    }
    return settore < widget.azioni.length ? settore : null;
  }

  void _muovi(Offset posizione) {
    if (_animazioneLenti.value < .999) return;
    final prossimo = _indiceDaPunto(posizione);
    final spostamento = _posizioneLuce == null
        ? double.infinity : (posizione - _posizioneLuce!).distance;
    if (_sorvolato != prossimo || spostamento >= _sogliaLuce) {
      setState(() {
        _sorvolato = prossimo;
        _posizioneLuce = prossimo == null ? null : posizione;
      });
    }
  }

  void _pressione(Offset posizione) {
    if (_animazioneLenti.value < .999) return;
    final settore = _indiceDaPunto(posizione);
    setState(() {
      _sorvolato = settore;
      _premuto = settore;
      _posizioneLuce = settore == null ? null : posizione;
    });
  }

  void _rilascio(Offset posizione) {
    if (_animazioneLenti.value < .999) return;
    final completato = _indiceDaPunto(posizione);
    final precedente = _premuto;
    setState(() {
      _premuto = null;
      _sorvolato = completato;
      _posizioneLuce = completato == null ? null : posizione;
    });
    // Si esegue soltanto se premi e rilasci sullo stesso spicchio.
    if (precedente != null && precedente == completato) {
      widget.onSelezione(precedente);
    }
  }

  @override
  Widget build(BuildContext context) {
    final diametro = widget.diametro;
    final centro = diametro / 2;
    final raggioEtichette = diametro * .327;
    final evidenziato = _sorvolato ?? widget.attivo;
    final riduciAnimazioni = MediaQuery.disableAnimationsOf(context);
    // Coordinate normalizzate per i gradienti Flutter: da -1 a +1.
    final luce = _posizioneLuce == null
        ? const Alignment(-.45, -.75)
        : Alignment(
            ((_posizioneLuce!.dx / diametro) * 2 - 1).clamp(-1.0, 1.0),
            ((_posizioneLuce!.dy / diametro) * 2 - 1).clamp(-1.0, 1.0),
          );

    return SizedBox(
      width: diametro,
      height: diametro,
      child: MouseRegion(
        cursor: _sorvolato == null
            ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onHover: (evento) => _muovi(evento.localPosition),
        onExit: (_) => setState(() {
          _sorvolato = null;
          _premuto = null;
          _posizioneLuce = null;
        }),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (evento) => _pressione(evento.localPosition),
          onPointerUp: (evento) => _rilascio(evento.localPosition),
          onPointerCancel: (_) => setState(() => _premuto = null),
          child: Stack(
            children: [
              // Un'animazione autonoma per ognuna delle otto lenti.
              for (var settore = 0; settore < 8; settore++)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _animazioneLenti,
                      builder: (context, animato) {
                        final progresso = _progressoSettore(settore);
                        final centro = widget.diametro / 2;
                        final angolo = -math.pi / 2 + settore * math.pi / 4;
                        final offset = (1 - progresso) * widget.diametro * .15;
                        return Opacity(
                          opacity: progresso,
                          child: Transform.translate(
                            offset: Offset(math.cos(angolo) * -offset,
                                math.sin(angolo) * -offset),
                            child: Transform.scale(
                              scale: .76 + .24 * progresso,
                              child: animato,
                            ),
                          ),
                        );
                      },
                      child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        end: settore == _premuto ? .25 :
                            settore == _sorvolato ? 1.0 : 0.0,
                      ),
                      duration: riduciAnimazioni
                          ? Duration.zero : const Duration(milliseconds: 190),
                      curve: Curves.easeOutCubic,
                      builder: (context, intensita, child) {
                        final scala = 1 + intensita * .034;
                        return Transform.scale(
                          scale: scala,
                          child: ClipPath(
                            clipper: _SettoreVetroClipper(settore),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: const Alignment(-.55, -.83),
                                  radius: 1.27,
                                  colors: settore == evidenziato
                                      ? [
                                          Color.lerp(widget.accento,
                                              Colors.white, intensita * .30)!,
                                          const Color(0xFF5B9BF1),
                                          const Color(0xFF5140C7),
                                        ]
                                      : settore <= 2 || settore == 7
                                          ? const [
                                              Color(0xFF8BE7FF),
                                              Color(0xFF418FE7),
                                              Color(0xFF585DD1),
                                            ]
                                          : const [
                                              Color(0xFFD9B1FF),
                                              Color(0xFF8D87E7),
                                              Color(0xFF5650CE),
                                            ],
                                ),
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(
                                        alpha: .29 + intensita * .27),
                                      Colors.white.withValues(
                                        alpha: .08 + intensita * .10),
                                      Colors.transparent,
                                    ],
                                    stops: const [0, .49, 1],
                                  ),
                                ),
                                child: TweenAnimationBuilder<Alignment>(
                                  // La luce speculare segue il puntatore e
                                  // rallenta naturalmente vicino al centro.
                                  tween: AlignmentTween(
                                    end: settore == _sorvolato
                                        ? luce : const Alignment(-.45, -.75),
                                  ),
                                  duration: riduciAnimazioni
                                      ? Duration.zero
                                      : const Duration(milliseconds: 110),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, puntoLuce, _) {
                                    return DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: RadialGradient(
                                          center: puntoLuce,
                                          radius: .58,
                                          colors: [
                                            Colors.white.withValues(
                                              alpha: settore == _sorvolato
                                                  ? .53 : .14),
                                            Colors.white.withValues(
                                              alpha: settore == _sorvolato
                                                  ? .16 : .04),
                                            Colors.transparent,
                                          ],
                                          stops: const [0, .32, 1],
                                        ),
                                      ),
                                      child: child,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      // Trama speculare di base applicata a tutte le lenti.
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-.7, -1),
                            end: Alignment(.7, 1),
                            colors: [
                              Color(0x33FFFFFF),
                              Color(0x00FFFFFF),
                              Color(0x18FFFFFF),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _animazioneLenti,
                    builder: (context, _) => Opacity(
                      opacity: _animazioneLenti.value,
                      child: CustomPaint(
                    painter: _ContorniRingPainter(
                      accento: widget.accento,
                      attivo: widget.attivo,
                      sorvolato: _sorvolato,
                      premuto: _premuto,
                    ),
                    ),
                    ),
                  ),
                ),
              ),
              for (var indice = 0; indice < widget.azioni.length; indice++)
                Positioned(
                  left: centro +
                      math.cos(-math.pi / 2 + indice * math.pi / 4) *
                          raggioEtichette - 65,
                  top: centro +
                      math.sin(-math.pi / 2 + indice * math.pi / 4) *
                          raggioEtichette - 51,
                  width: 130,
                  height: 102,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _animazioneLenti,
                      builder: (context, child) => Opacity(
                        opacity: _progressoSettore(indice),
                        child: Transform.scale(
                          scale: .8 + .2 * _progressoSettore(indice),
                          child: child,
                        ),
                      ),
                      child: AnimatedScale(
                      scale: indice == _premuto ? .93 :
                          indice == _sorvolato ? 1.085 : 1,
                      duration: riduciAnimazioni
                          ? Duration.zero : const Duration(milliseconds: 175),
                      curve: Curves.easeOutBack,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(widget.azioni[indice].icona,
                            size: 39,
                            color: Colors.white,
                            shadows: const [
                              Shadow(color: Color(0xCC12439C), blurRadius: 12),
                            ],
                          ),
                          const SizedBox(height: 9),
                          _testo(widget.azioni[indice].titolo, 15,
                              Colors.white, FontWeight.w700),
                        ],
                      ),
                    ),
                    ),
                  ),
                ),
              Positioned(
                left: centro - 94,
                top: centro - 94,
                width: 188,
                height: 188,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _animazioneLenti,
                    builder: (context, child) => Opacity(
                      opacity: Curves.easeOut.transform(
                        _animazioneLenti.value.clamp(0.0, 1.0)),
                      child: Transform.scale(
                        scale: .75 + .25 * _animazioneLenti.value,
                        child: child,
                      ),
                    ),
                    child: AnimatedContainer(
                    duration: riduciAnimazioni
                        ? Duration.zero : const Duration(milliseconds: 230),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(colors: [
                        Color(0xFF08CEFF),
                        Color(0xFF4864ED),
                        Color(0xFF9E41E8),
                      ]),
                      border: Border.all(
                        color: const Color(0xFFE8F8FF), width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: _violetto.withValues(
                            alpha: _sorvolato == null ? .75 : 1),
                          blurRadius: _sorvolato == null ? 28 : 40,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 55,
                          height: 55,
                          child: CustomPaint(painter: _LogoSpirale()),
                        ),
                        const SizedBox(height: 6),
                        _testo(_sorvolato == null
                            ? 'GlassRing'
                            : widget.azioni[_sorvolato!].titolo,
                            _sorvolato == null ? 25 : 22,
                            Colors.white, FontWeight.w800),
                        if (_sorvolato != null)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text('Rilascia per eseguire',
                              style: TextStyle(
                                fontSize: 11, color: Colors.white)),
                          ),
                      ],
                    ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simbolo originale composto da cinque archi intrecciati.
/// È vettoriale, quindi resta nitido con qualsiasi fattore di scala.
class _LogoSpirale extends CustomPainter {
  const _LogoSpirale();

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width / 2, size.height / 2);
    final raggio = size.width * .33;
    for (var i = 0; i < 5; i++) {
      final angolo = (2 * math.pi * i / 5);
      final centroArco = Offset(
        centro.dx + math.cos(angolo) * 7,
        centro.dy + math.sin(angolo) * 7,
      );
      final box = Rect.fromCircle(center: centroArco, radius: raggio);
      canvas.drawArc(box, angolo - .55, math.pi * 1.16, false, Paint()
        ..color = Colors.white.withValues(alpha: .86)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.3
        ..strokeCap = StrokeCap.round);
    }
    canvas.drawCircle(centro, 3.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Path di un singolo settore anulare: due archi concentrici.
/// Un ClipPath dedicato per spicchio evita l'effetto «icone sospese»
/// osservato nella v0.3.4 in alcune configurazioni del renderer macOS.
class _SettoreVetroClipper extends CustomClipper<Path> {
  const _SettoreVetroClipper(this.indice);
  final int indice;

  @override
  Path getClip(Size size) => _geometriaSettore(size, indice);

  @override
  bool shouldReclip(covariant _SettoreVetroClipper oldClipper) =>
      oldClipper.indice != indice;
}

/// La geometria è comune al ritaglio colorato e al bordo lucido.
/// I bordi non dipendono dal gradiente e le otto lenti rimangono separate.
Path _geometriaSettore(Size size, int indice) {
  final centro = Offset(size.width / 2, size.height / 2);
  final esterno = size.shortestSide * .485;
  final interno = size.shortestSide * .182;
  const passo = math.pi / 4;
  const spazio = .028;
  final inizio = -math.pi / 2 - passo / 2 + indice * passo + spazio;
  final angolo = passo - 2 * spazio;
  final fine = inizio + angolo;

  Offset punto(double r, double a) =>
      Offset(centro.dx + r * math.cos(a), centro.dy + r * math.sin(a));

  // Path.arcTo con useCenter=false percorre due circonferenze.
  // Le direzioni opposte chiudono un settore ad anello, senza incroci.
  return Path()
    ..moveTo(punto(esterno, inizio).dx, punto(esterno, inizio).dy)
    ..arcTo(Rect.fromCircle(center: centro, radius: esterno),
        inizio, angolo, false)
    ..lineTo(punto(interno, fine).dx, punto(interno, fine).dy)
    ..arcTo(Rect.fromCircle(center: centro, radius: interno),
        fine, -angolo, false)
    ..close();
}

/// I riflessi e il bordo vengono dipinti sopra i ClipPath.
/// Il bordo rimane visibile anche quando l'effetto Liquid Glass è disattivato.
/// Contorni luminosi delle otto lenti, indipendenti dal loro colore.
/// Bordo di vetro con tre livelli: ombra, riflesso e filo luminoso.
/// La risposta a hover e pressione è indipendente dalla selezione attiva.
class _ContorniRingPainter extends CustomPainter {
  const _ContorniRingPainter({
    required this.accento,
    required this.attivo,
    this.sorvolato,
    this.premuto,
  });

  final Color accento;
  final int attivo;
  final int? sorvolato;
  final int? premuto;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 8; i++) {
      final path = _geometriaSettore(size, i);
      final hover = i == sorvolato;
      final press = i == premuto;
      final colore = hover || i == attivo
          ? accento : const Color(0xFFCDF6FF);

      canvas.drawPath(
        path,
        Paint()
          ..color = colore.withValues(
            alpha: hover ? .87 : press ? .35 : .52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = hover ? 16 : 10
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );

      // Luce speculare: più forte sul settore sotto al puntatore.
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(
            alpha: hover ? 1 : press ? .62 : .91)
          ..style = PaintingStyle.stroke
          ..strokeWidth = hover ? 3.8 : 2.5
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.drawPath(
        path,
        Paint()
          ..color = colore.withValues(alpha: hover ? .48 : .20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = hover ? 6 : 4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ContorniRingPainter old) =>
      old.accento != accento || old.attivo != attivo ||
      old.sorvolato != sorvolato || old.premuto != premuto;
}

/// Ritaglia dal concept originale SOLO la zona illustrativa del mouse.
/// Non dipende da URL esterni. Se manca l'asset mostra un'icona semantica.
/// Illustrazione isolata del modello. Non usa ritagli dello screenshot:
/// ogni PNG ha sfondo trasparente ed è incluso nel pacchetto offline.
/// I nomi nel catalogo non rappresentano una connessione hardware rilevata.
class ConceptMouse extends StatelessWidget {
  const ConceptMouse({
    super.key,
    required this.dispositivo,
    required this.width,
    required this.height,
  });

  final DispositivoCatalogo dispositivo;
  final double width;
  final double height;

  String? get _risorsa {
    final nome = dispositivo.nome.toLowerCase();
    if (nome.contains('mx master 2s')) {
      return 'assets/devices/mx_master_2s.png';
    }
    if (nome.contains('mx master 3s')) {
      return 'assets/devices/mx_master_3s.png';
    }
    if (nome.contains('mx anywhere 3')) {
      return 'assets/devices/mx_anywhere_3.png';
    }
    if (nome.contains('mx vertical')) {
      return 'assets/devices/mx_vertical.png';
    }
    return null;
  }

  Widget _placeholder() {
    return Icon(
      dispositivo.tipo == 'Trackpad'
          ? Icons.touch_app_rounded
          : Icons.mouse_rounded,
      color: const Color(0xFF344D80).withValues(alpha: .75),
      size: math.min(width, height) * .56,
    );
  }

  @override
  Widget build(BuildContext context) {
    final file = _risorsa;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Alone delicato dietro alla sagoma, senza sfondo rettangolare.
          Positioned(
            left: width * .13,
            right: width * .13,
            bottom: height * .09,
            height: height * .30,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3151A0).withValues(alpha: .17),
                    blurRadius: 22,
                    spreadRadius: 0,
                  ),
                ],
              ),
            ),
          ),
          if (file == null)
            _placeholder()
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              child: Image.asset(
                file,
                width: width,
                height: height,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
                errorBuilder: (context, error, stackTrace) => _placeholder(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sfondo interamente vettoriale: gradiente e nastri luminosi curvi.
/// Sfondo vettoriale ispirato al concept: seta blu/viola e riflessi.
/// L'immagine del concept NON viene usata come sfondo dell'app: ogni
/// elemento del layout rimane interattivo e indipendente.
class _SfondoLiquidGlass extends CustomPainter {
  const _SfondoLiquidGlass();

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRect(area, Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        const [
          Color(0xFF1656B3),
          Color(0xFF3B78D9),
          Color(0xFF8068D8),
          Color(0xFF1777CD),
        ],
        const [.0, .38, .69, 1.0],
      ));

    final bagliori = <(Offset, double, Color)>[
      (const Offset(70, 280), 590, const Color(0xFF23D2FF)),
      (const Offset(800, 90), 640, const Color(0xFFE7C5FF)),
      (const Offset(1570, 200), 590, const Color(0xFF3FDBFF)),
      (const Offset(210, 970), 620, const Color(0xFFCA79FD)),
    ];
    for (final (punto, raggio, colore) in bagliori) {
      canvas.drawCircle(punto, raggio, Paint()
        ..shader = ui.Gradient.radial(punto, raggio, [
          colore.withValues(alpha: .36),
          colore.withValues(alpha: .13),
          Colors.transparent,
        ], const [.0, .38, 1]));
    }

    // Nastri translucidi: ombra, superficie e contorno lucido.
    final nastri = <Path>[
      Path()
        ..moveTo(-230, 45)
        ..cubicTo(245, 490, 270, -210, 780, -70)
        ..cubicTo(1160, 135, 1060, 470, 1790, -120),
      Path()
        ..moveTo(-230, 430)
        ..cubicTo(330, -10, 450, 880, 1040, 350)
        ..cubicTo(1220, 185, 1380, 170, 1740, 440),
      Path()
        ..moveTo(-180, 955)
        ..cubicTo(260, 520, 490, 1200, 820, 790)
        ..cubicTo(1060, 540, 1360, 885, 1790, 640),
    ];
    for (var i = 0; i < nastri.length; i++) {
      final nastro = nastri[i];
      canvas.drawPath(nastro, Paint()
        ..color = const Color(0xFFC7A0FF).withValues(alpha: .14)
        ..strokeWidth = 180
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48));
      canvas.drawPath(nastro, Paint()
        ..color = Colors.white.withValues(alpha: .11)
        ..strokeWidth = 32
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13));
      canvas.drawPath(nastro, Paint()
        ..color = Colors.white.withValues(alpha: i == 0 ? .24 : .16)
        ..strokeWidth = i == 0 ? 2.2 : 1.6
        ..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Text _testo(String testo, double grandezza, Color colore,
    [FontWeight peso = FontWeight.w500]) =>
  Text(testo, style: TextStyle(
    fontSize: grandezza, color: colore, fontWeight: peso,
    height: 1.12,
  ));
