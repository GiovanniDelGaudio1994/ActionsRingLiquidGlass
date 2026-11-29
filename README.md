# GlassRing Studio — Actions Ring Liquid Glass

**Un launcher radiale open source per desktop**, sviluppato in Flutter/Dart. Il progetto nasce per attivare un menu personalizzato con il pulsante superiore del Logitech MX Master 2S e si estende a mouse e trackpad.

> **Versione 0.4.3 Floating 3D Preview.** Prototipo di laboratorio: macOS è stato provato con una versione precedente. Questa revisione richiede ancora test di compilazione sul Mac. Le funzioni indicate come sperimentali non sono garantite.

![GlassRing Studio — concept ufficiale Liquid Glass](assets/glassring-official-concept.jpg)

*Concept UI ufficiale approvato — rappresentazione grafica della direzione di design, non screenshot della release attuale.*

## Funzioni disponibili nel prototipo

- Dashboard 1585×992 ispirata al concept ufficiale: otto settori anulari ritagliati con ClipPath, gradienti luminosi e ring interattivo, simbolo vettoriale, pannelli Liquid Glass stratificati e fascia dispositivi.
- Scorciatoia globale **Control + Option + G** (macOS) quando l'app è in esecuzione.
- Apertura di app e strumenti tramite comandi del sistema operativo; una funzione potrebbe non essere disponibile su tutte le piattaforme.
- Catalogo dispositivi scorrevole e scansione dei nomi HID attivi su macOS: nessun mouse viene dichiarato connesso perché semplicemente selezionato.
- Schermate **Actions, Profiles, Devices, Appearance, Settings** utilizzabili; riordino azioni e profili con configurazioni indipendenti, preferenze locali persistenti.
- Barra titolo macOS nativa: eliminati i tre pulsanti colorati finti nel layout Flutter. La v0.3.2 imposta anche la barra AppKit standard, non trasparente, e uno sfondo finestra opaco.
- Configurazione del pulsante superiore tramite Logitech Options/Options+, quando disponibile.

## Limiti e stato dei test

- Il menu radiale è **dentro la finestra**, non ancora un overlay autonomo in corrispondenza del cursore.
- La dashboard usa un layout di riferimento scalabile: il design è orientato al desktop e può risultare piccolo sugli schermi stretti.
- Le immagini dei quattro mouse sono **illustrazioni scontornate dal concept**, generate e pubblicate in PNG trasparente; non sono fotografie ufficiali dei prodotti.
- La v0.3.2 è stata avviata sul Mac; la v0.3.5 sostituisce il rendering dei settori con otto ClipPath indipendenti, evitando le lenti invisibili osservate su macOS, e separa Ring e pannello destro. È necessaria una nuova verifica grafica macOS.
- Il rilevamento dei nomi HID è una **prima implementazione sperimentale**: se macOS fornisce un nome diverso, un dispositivo fisicamente collegato può apparire non rilevato. Non sono ancora disponibili lettura batteria e riconoscimento universale.
- Il ricevitore del Function Trackpad K304 è in analisi: la coppia USB `05AC:0265` è **un identificativo candidato**, non una firma esclusiva verificata.
- Bluetooth e collegamenti USB continuano a essere gestiti da macOS.
- Non sono implementate vibrazioni fisiche per l'MX Master 2S: manca un attuatore aptico.
- Windows e Linux sono obiettivi progettuali, non release collaudate.

## Requisiti

Flutter (canale stable), Dart, Xcode/CocoaPods per macOS. La versione minima macOS del progetto è **12.0**.

## Aggiornare GlassRing con un solo script

La procedura sicura aggiorna il branch `main` senza forzare il ripristino dei file modificati, aggiorna Flutter, corregge il deployment target macOS se necessario, esegue analisi e test.

Da una copia già aggiornata del repository:

```bash
bash scripts/aggiorna_glassring.sh --run
```

Per la **prima esecuzione**, quando lo script non è ancora presente nella copia locale, scaricalo dal tuo repository pubblico:

```bash
cd ~/development/ActionsRingLiquidGlass
curl -fsSL https://raw.githubusercontent.com/GiovanniDelGaudio1994/ActionsRingLiquidGlass/main/scripts/aggiorna_glassring.sh -o /tmp/glassring-aggiorna.sh
bash /tmp/glassring-aggiorna.sh --run
```

Lo script si interrompe se trova modifiche locali ai file Git versionati: conservale con un commit o `git stash` prima di proseguire. Non esegue `git reset --hard`, non cancella file sorgente né cambia branch. Per dettagli consultare [Installazione macOS](docs/INSTALLAZIONE_MACOS.md).

## Avvio su macOS

```bash
git clone https://github.com/GiovanniDelGaudio1994/ActionsRingLiquidGlass.git
cd ActionsRingLiquidGlass
flutter create --platforms=macos,windows,linux .
flutter pub get
bash scripts/fix_macos_deployment.sh
flutter run -d macos
```

Se Xcode segnala un deployment target troppo vecchio, consultare [INSTALLAZIONE_MACOS.md](docs/INSTALLAZIONE_MACOS.md).

## Struttura

- `lib/main.dart`: avvio dell'app e configurazione della finestra.
- `lib/ui/concept_dashboard.dart`: rendering Liquid Glass, Ring a spicchi, interazioni e ritagli delle illustrazioni.
- `lib/services/azioni.dart`: modelli delle azioni e dei dispositivi e comandi desktop.
- `lib/services/rilevatore_dispositivi.dart`: scansione dei prodotti HID attivi di macOS.
- `lib/ui/sezioni_studio.dart`: schermate con controlli reali per azioni, profili, rilevamento, aspetto e impostazioni.
- `docs/ARCHITETTURA.md`: classi, responsabilità e flusso degli eventi, in italiano.
- `docs/COLLOQUIO_TECNICO.md`: domande con spiegazioni e limiti dichiarati.
- `assets/copertina-glassring.svg`: grafica originale vettoriale, non fotografia di prodotto.

## Licenza e marchi

Codice distribuito con **GNU AGPL-3.0-only** (consultare `LICENSE`). Logitech e Apple sono marchi dei rispettivi titolari; GlassRing è un progetto indipendente, non affiliato ai produttori. Non includiamo fotografie di prodotti prese da siti terzi senza licenza di redistribuzione.

**Autore:** Giovanni Del Gaudio · [Portfolio](https://giovannidelgaudio.it/) · [Profilo GitHub](https://github.com/GiovanniDelGaudio1994)

### Asset mouse offline (v0.3.6)

Le quattro illustrazioni trasparenti si trovano in `assets/devices/` e vengono caricate da `ConceptMouse` tramite `Image.asset`. Se un modello non ha un'illustrazione, la UI mostra un'icona neutra, senza inventare una foto del prodotto. Lo script `tools/genera_immagini_mouse.py` rigenera le risorse partendo dal concept ufficiale.

## Action Ring fluttuante — v0.4.0 Preview

GlassRing registra la scorciatoia globale **Control + Option + G** con `hotkey_manager`. Quando l'app è in esecuzione, la scorciatoia trasforma temporaneamente la finestra in un **Action Ring compatto, centrato e sempre in primo piano**, con sfondo trasparente su macOS tramite AppKit. Il Ring entra con un'animazione di scala e dissolvenza, offre le otto azioni configurate, si chiude premendo Esc o nuovamente la scorciatoia e ripristina la dashboard quando necessario.

Per usare il **clic della rotella del Logitech MX Master 2S**, associa quel pulsante alla scorciatoia `Ctrl + Option + G` nelle impostazioni di Logitech Options/Options+, se il software e il profilo del mouse consentono la rimappatura. L'app non intercetta direttamente e indiscriminatamente il clic centrale HID: senza tale assegnazione, il clic centrale conserva il suo normale comportamento.

Puoi scegliere **Modalità discreta** nella dashboard per nasconderla senza chiudere il processo. La hotkey rimane registrata; al termine di un'azione, la finestra torna nascosta, così torni all'applicazione che stavi usando. Il pulsante **Dashboard** presente nell'overlay riapre le impostazioni.

La configurazione nativa viene applicata da `bash scripts/aggiorna_glassring.sh --run`: lo script `scripts/fix_macos_overlay.sh` integra un canale `glassring/window` nel `MainFlutterWindow.swift` generato localmente, mantenendo un backup. La versione va ancora collaudata sul Mac prima di considerare la trasparenza e la gestione della finestra definitive.

## Interazione 3D Glass — v0.4.1

Prima iterazione dei controlli radiali 3D: ogni spicchio conserva il proprio `ClipPath` e ora risponde a **hover** con lieve rilievo, riflessi e contorni luminosi, a **pressione** con compressione visiva e a **selezione** con l'accento definito nei profili. Il centro del Ring mostra un'anteprima dell'azione sorvolata. La hit detection usa angolo e distanza dal centro: i vuoti tra gli spicchi e il cerchio centrale non eseguono comandi. La callback scatta soltanto quando pressione e rilascio avvengono sullo stesso settore. Sono stati aggiunti test di interazione (da validare nella pipeline) e l'overlay v0.4.0 rimane disponibile.

Si tratta di animazioni **renderizzate in Flutter**, non di autentico 3D geometrico né di feedback aptico hardware. La qualità della resa macOS rimane da confermare sul dispositivo di test.

## v0.4.2 — Dynamic Glass Effects

Gli otto spicchi del Ring ora hanno un **riflesso speculare mobile** che segue il puntatore all'interno del settore attivo. Il punto luminoso è interpolato in 110 ms, con campionamento degli spostamenti di almeno 7 punti per limitare ricostruzioni superflue. Il rilievo durante hover è più marcato (3,4%) e la risposta della pressione è preservata. I testi e il centro animano con curve più morbide; le animazioni rispettano `MediaQuery.disableAnimationsOf(context)` per la riduzione del movimento.

I clic restano vincolati alla geometria degli spicchi e all'evento di rilascio nello stesso settore. Non vengono aggiunte dipendenze. L'effetto è simulato in Flutter, non richiede GPU esterne e deve essere verificato visivamente sul Mac per valutarne la fluidità.

## v0.4.3 — Floating 3D Animation

All'apertura dell'overlay gli otto settori si dispiegano dal centro con intervallo progressivo di circa 42 ms, ingrandimento (76→100%) e dissolvenza; il centro risponde allo stesso controller. Il menu diventa selezionabile solo al termine dell'apertura. Alla chiusura (Esc, hotkey, pulsante o selezione di un'azione), il Ring inverte l'animazione prima di ripristinare la finestra. La dashboard continua a utilizzare gli otto settori sempre visibili e non risente di queste transizioni.

L'implementazione usa `AnimationController` e `AnimatedBuilder` Flutter senza pacchetti aggiuntivi; preserva la hit detection e i riflessi dinamici v0.4.2. Il test automatico comprende anche la prevenzione dei clic durante l'entrata. In modalità **Reduced Motion**, la durata delle transizioni viene azzerata. Questa è una preview che deve essere controllata visivamente su macOS prima di considerare definitivo il movimento dell'overlay.
