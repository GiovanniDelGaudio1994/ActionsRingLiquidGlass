# Avvio GlassRing su macOS (Apple Silicon e Intel)

## Requisiti
- macOS 12 o successivo
- Flutter stable, Xcode e CocoaPods installati
- I plugin supportati dal sistema devono poter funzionare su macOS 12+

## Installazione iniziale

```bash
git clone https://github.com/GiovanniDelGaudio1994/ActionsRingLiquidGlass.git
cd ActionsRingLiquidGlass
flutter doctor
flutter create --platforms=macos .
flutter pub get
```

Il repository contiene il sorgente Flutter, **non** il progetto nativo `macos/`; Flutter lo genera localmente con `flutter create`.

## Correggere gli errori «deployment target 10.13 / 10.15»

Il Mac usa una versione Xcode che richiede **macOS 12.0** come deployment target minimo. Dopo la generazione dei file nativi, eseguire:

```bash
cd ~/development/ActionsRingLiquidGlass
git pull origin main
bash scripts/fix_macos_deployment.sh
flutter analyze
flutter run -d macos
```

Lo script (commentato in italiano) compie queste operazioni:
1. Aggiorna il file `macos/Runner.xcodeproj/project.pbxproj` per Runner e Flutter Assemble.
2. Imposta `platform :osx, '12.0'` in `macos/Podfile`.
3. Nel `post_install` impone `12.0` anche per **HotKey**, **FlutterMacOS** e gli altri target Pods.
4. Elimina soltanto Pods e lockfile **generati localmente** e rigenera le dipendenze.

Non modifica automaticamente impostazioni della firma digitale, identificatori del bundle o codice Dart. Se hai personalizzato il Podfile o Xcode, controlla il diff locale prima dell'esecuzione.

**Non lanciare di nuovo `flutter create .` dopo il fix**, perché potrebbe ripristinare alcuni valori predefiniti.

## Scorciatoia del mouse

Configurare il pulsante superiore del Logitech MX Master 2S affinché invii Control + Option + G. Se l'app non può registrare la scorciatoia, verificare eventuali conflitti e le autorizzazioni macOS.

## Verifica

`flutter analyze` e `flutter test` sono controlli del codice, non un sostituto del build Xcode su macOS. Il rendering Liquid Glass v0.3 va ancora verificato su hardware reale.
