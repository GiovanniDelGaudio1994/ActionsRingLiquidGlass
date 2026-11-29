#!/usr/bin/env bash
# GlassRing Studio — correzione del deployment target macOS.
# Compatibile con la shell zsh del Mac: questo file viene eseguito con bash.
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f macos/Runner.xcodeproj/project.pbxproj || ! -f macos/Podfile ]]; then
  echo "ERRORE: mancano i file macOS di Flutter."
  echo "Dalla radice del progetto esegui: flutter create --platforms=macos ."
  exit 1
fi

echo "[GlassRing] Impostazione macOS minimo: 12.0"
python3 - <<'PY'
from pathlib import Path
import re

pbx = Path("macos/Runner.xcodeproj/project.pbxproj")
text = pbx.read_text(encoding="utf-8")
pattern = r"(MACOSX_DEPLOYMENT_TARGET\s*=\s*)[0-9.]+(\s*;)"
updated, count = re.subn(pattern, r"\g<1>12.0\2", text)
if count == 0:
    raise SystemExit("ERRORE: nessun MACOSX_DEPLOYMENT_TARGET trovato in project.pbxproj")
pbx.write_text(updated, encoding="utf-8")
print(f"[GlassRing] Runner/Flutter Assemble: {count} valori aggiornati")

podfile = Path("macos/Podfile")
text = podfile.read_text(encoding="utf-8")

# Sostituiamo l'eventuale platform attivo o commentato.
text, count = re.subn(
    r"(?m)^[ \t]*#?[ \t]*platform[ \t]+:osx[ \t]*,[ \t]*['\"][^'\"]+['\"].*$",
    "platform :osx, '12.0'",
    text,
)
if count == 0:
    text = "platform :osx, '12.0'\n" + text

# Il template Flutter chiama questo helper per ogni target.
# A valle dell'helper alziamo anche i target HotKey, FlutterMacOS e plugin.
hook = "flutter_additional_macos_build_settings(target)"
override = """flutter_additional_macos_build_settings(target)
    # GlassRing: anche le dipendenze CocoaPods richiedono macOS >= 12.0.
    target.build_configurations.each do |configuration|
      configuration.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '12.0'
    end"""
if "configuration.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '12.0'" not in text:
    if hook not in text:
        raise SystemExit(
            "ERRORE: struttura Podfile diversa dal template Flutter. "
            "Non modifico il blocco post_install automaticamente."
        )
    text = text.replace(hook, override, 1)
podfile.write_text(text, encoding="utf-8")
print("[GlassRing] Podfile e post_install: macOS 12.0")
PY

echo "[GlassRing] Rimozione Pods generati con target obsoleto..."
rm -rf macos/Pods macos/Podfile.lock

echo "[GlassRing] Flutter clean e risoluzione dipendenze..."
flutter clean
flutter pub get

echo "[GlassRing] Rigenerazione dei Pods..."
(
  cd macos
  pod install
)

echo "[GlassRing] Verifica deployment target nel progetto Runner:"
grep -n 'MACOSX_DEPLOYMENT_TARGET' macos/Runner.xcodeproj/project.pbxproj | head -12

echo ""
echo "[GlassRing] Fatto. Ora esegui:"
echo "  flutter run -d macos"
