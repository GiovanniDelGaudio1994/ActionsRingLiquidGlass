#!/usr/bin/env bash
# GlassRing Studio — aggiorna in sicurezza il progetto Flutter su macOS.
# Avvio: bash scripts/aggiorna_glassring.sh [--run]
set -Eeuo pipefail

CARTELLA="$(printenv GLASSRING_DIR || true)"
if [[ -z "$CARTELLA" ]]; then
  CARTELLA="$HOME/development/ActionsRingLiquidGlass"
fi
AVVIA=false
for opzione in "$@"; do
  case "$opzione" in
    --run) AVVIA=true ;;
    --help|-h)
      echo "Uso: bash aggiorna_glassring.sh [--run]"
      echo "Per cartelle alternative: GLASSRING_DIR=/percorso/progetto bash aggiorna_glassring.sh"
      exit 0 ;;
    *) echo "Opzione sconosciuta: $opzione" >&2; exit 2 ;;
  esac
done

info() { printf '\n[GlassRing] %s\n' "$*"; }
ferma() { printf '\n[GlassRing] ERRORE: %s\n' "$*" >&2; exit 1; }
trap 'echo "[GlassRing] Operazione interrotta alla riga $LINENO. Nessun reset forzato." >&2' ERR

command -v git >/dev/null || ferma "Git non trovato."
command -v flutter >/dev/null || ferma "Flutter non trovato nel PATH."
[[ -d "$CARTELLA/.git" ]] || ferma "Repository assente in $CARTELLA"
cd "$CARTELLA"

[[ "$(git branch --show-current)" == "main" ]] || \
  ferma "Devi essere sul branch main."

# Blocca modifiche ai file versionati; i file nativi macos/ non versionati
# restano intatti. Non vengono eseguiti reset --hard né clean -fd.
if ! git diff --quiet || ! git diff --cached --quiet; then
  git status --short
  ferma "Modifiche locali ai file versionati. Crea un commit oppure usa git stash."
fi

info "Versione locale: $(git rev-parse --short HEAD)"
git fetch origin main
if [[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/main)" ]]; then
  info "Applicazione degli aggiornamenti Git (solo fast-forward)..."
  git merge --ff-only origin/main
else
  info "Codice già aggiornato."
fi
info "Commit aggiornato: $(git rev-parse --short HEAD)"

if [[ ! -f macos/Runner.xcodeproj/project.pbxproj || ! -f macos/Podfile ]]; then
  info "Creazione dei file macOS mancanti..."
  flutter create --platforms=macos .
fi

info "Installazione dipendenze Dart..."
flutter pub get

# Impone target macOS 12.0 anche ai Pods HotKey e FlutterMacOS.
if grep -Eq 'MACOSX_DEPLOYMENT_TARGET[[:space:]]*=[[:space:]]*(10|11)\.' \
    macos/Runner.xcodeproj/project.pbxproj ||
   ! grep -Fq "configuration.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '12.0'" macos/Podfile ||
   ! grep -Eq "^[[:space:]]*platform[[:space:]]+:osx,[[:space:]]*'12\.0'" macos/Podfile; then
  [[ -f scripts/fix_macos_deployment.sh ]] || \
    ferma "Script fix_macos_deployment.sh non disponibile."
  command -v pod >/dev/null || ferma "CocoaPods non è disponibile."
  BACKUP=".glassring-backups/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$BACKUP"
  cp macos/Podfile "$BACKUP/Podfile"
  cp macos/Runner.xcodeproj/project.pbxproj "$BACKUP/project.pbxproj"
  info "Backup configurazioni native: $BACKUP"
  bash scripts/fix_macos_deployment.sh
else
  info "Deployment target macOS già impostato correttamente."
fi

# Ripristina i veri controlli finestra macOS: non disegna semafori Flutter.
if [[ -f scripts/fix_macos_titlebar.sh ]]; then
  info "Configurazione barra titolo macOS standard..."
  bash scripts/fix_macos_titlebar.sh
fi

# Finestra flottante Action Ring con trasparenza AppKit.
# Lo script mantiene le modifiche native locali e fa un backup Swift.
if [[ -f scripts/fix_macos_overlay.sh ]]; then
  info "Installazione Action Ring flottante su macOS..."
  bash scripts/fix_macos_overlay.sh
fi

info "Controllo statico Flutter..."
flutter analyze --no-fatal-infos
info "Esecuzione test..."
flutter test

echo ""
echo "==========================================="
echo " GlassRing aggiornato con successo"
echo " Commit: $(git rev-parse --short HEAD)"
echo " Versione: $(grep '^version:' pubspec.yaml | cut -d ' ' -f 2)"
echo "==========================================="

if "$AVVIA"; then
  info "Avvio della versione aggiornata..."
  flutter run -d macos
else
  info "Per avviare: flutter run -d macos"
fi
