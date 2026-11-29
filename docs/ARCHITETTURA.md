# Architettura GlassRing v0.3.1 (italiano)

## 1. Punto di avvio
`lib/main.dart` inizializza Flutter, usa `window_manager` per la finestra desktop e mostra `ConceptDashboard`.

## 2. Dati e servizi
`lib/services/azioni.dart` definisce `AzioneRing`, `DispositivoCatalogo`, le liste di catalogo e `EsecutoreAzioni`.
I modelli contengono dati immutabili. L'esecuzione dei comandi resta separata dai widget.
Il catalogo è illustrativo: la selezione di un mouse **non prova una connessione hardware**.

## 3. Stato dell'interfaccia
`ConceptDashboard` conserva nella propria `State` la visibilità della ruota, l'effetto vetro, la voce selezionata, il modello visualizzato e la posizione nello scaffale.
`setState()` aggiorna solo i widget interessati dal nuovo stato.

## 4. Menu radiale con tracciato vettoriale
`_PittoreSpicchi` disegna gli otto settori con i raggi interno/esterno e le funzioni trigonometriche, usando `Path.arcTo`.
`RingUfficiale` dispone sopra il disegno gli otto widget interattivi: l'utente seleziona un'azione e `EsecutoreAzioni` invoca il comando del sistema operativo.
Il cerchio centrale è un widget, non un'immagine fittizia.

## 5. Riferimento al concept
La vista usa una tavola di 1585×992 punti scalata con `FittedBox` per mantenere il posizionamento progettato.
`_SfondoLiquidGlass` crea sfondo e nastri con `CustomPainter`.
I pannelli impiegano `BackdropFilter`, `ImageFilter.blur`, bordi e trasparenze.
`ConceptMouse` carica illustrazioni scontornate offline da `assets/devices/*.png`; i modelli senza ritaglio mostrano un'icona.

## 6. Scorciatoia e limiti
`hotkey_manager` registra Ctrl+Option+G dove supportato. Il pulsante fisico Logitech va configurato separatamente per emettere questa scorciatoia.
Nessuna gesture HID globale, lettura batteria o pairing Bluetooth è implementata in v0.3.
La v0.3.1 esegue una prima lettura dei nomi dei dispositivi HID attivi con `ioreg -r -c IOHIDDevice -l -w 0` e li confronta con i nomi dei modelli specifici. Se il nome manca, presenta «Mouse non rilevato». La lettura può produrre falsi negativi e non ricava la batteria. Non confondere il concept con un prodotto ultimato.

## 7. Verifica
Eseguire `flutter create --platforms=macos,windows,linux .`, `flutter pub get`, `dart format lib`, `flutter analyze` e `flutter run -d macos` sul Mac di test.

## 8. Schermate realmente navigabili
`lib/ui/sezioni_studio.dart` implementa Actions (esegui/riordina), Profiles (crea, seleziona, elimina e conserva layout differenti), Devices (scansione), Appearance (vetro, visibilità Ring, accento) e Settings (scansione e informazioni). Le preferenze vengono salvate sul Mac mediante `shared_preferences`.

## 9. Barra superiore
La barra del titolo e i pulsanti rosso/giallo/verde restano di competenza di macOS attraverso la finestra nativa; non vengono disegnati finti pulsanti da Flutter.

## Immagini migliorate — v0.3.6
Le risorse trasparenti sono generate dal concept con `tools/genera_immagini_mouse.py`, versionate da GitHub Actions e consumate da `Image.asset` con `BoxFit.contain`. Gli asset non indicano la connessione del dispositivo. Modelli senza immagini hanno un placeholder.

## v0.4.0 — Action Ring overlay macOS
La scorciatoia globale passa da un semplice toggle sulla dashboard a `_commutaActionRing()`. La vista salva `windowManager.getBounds()` e la visibilità precedente, nasconde la finestra, imposta dimensione 640×640, titolo nascosto, trasparenza, always-on-top e centratura. Il widget `_costruisciActionRingFluttuante()` riutilizza `RingUfficiale` e anima scala e opacità in 290 ms. Esc e una seconda scorciatoia chiudono il menu. Al clic sull'azione, il Ring si chiude prima di `EsecutoreAzioni.esegui`.

Il canale Swift `glassring/window` con metodi `mostraOverlay` e `mostraDashboard` imposta l'opacità e il livello `NSWindow`, ripristinando lo stile originale. Lo script idempotente `scripts/fix_macos_overlay.sh` modifica soltanto il progetto macOS locale e genera un backup. L'assegnazione del clic centrale all'hotkey viene effettuata da Logitech Options/Options+; non si presume un accesso globale ai pulsanti HID.

## Dynamic Glass — v0.4.2
`_StatoRingUfficiale` conserva `_posizioneLuce` oltre allo spicchio sorvolato e premuto. `_muovi()` aggiorna il puntatore solo dopo spostamenti di almeno sette punti, evitando ricostruzioni a ogni singolo pixel. La posizione viene normalizzata in `Alignment` e interpolata con `TweenAnimationBuilder<Alignment>` per creare un hotspot radiale confinato al `ClipPath` dello spicchio. In modalità riduzione movimento, le durate vengono azzerate. La hit detection geometrica rimane invariata.

## v0.4.3 — Sequenza cinematografica
`RingUfficiale` accetta `animateEntrance` (default false); solo l'overlay passa `true`. Il `State` mantiene un `AnimationController` con entrata 560 ms e uscita 320 ms. `_progressoSettore(indice)` applica progressi sfalsati per gli otto segmenti, con `Transform.scale`, `Transform.translate` e opacità; etichette e nucleo seguono lo stesso controller. La callback di selezione è inibita finché l'apertura non termina. `_chiudiActionRing()` attende `animaChiusura()` tramite una GlobalKey prima di nascondere l'overlay, evitando il taglio secco dell'effetto. L'animazione è disattivabile tramite la preferenza di accessibilità del sistema.
