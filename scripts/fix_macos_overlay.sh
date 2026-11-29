#!/usr/bin/env bash
# GlassRing — integra il canale nativo AppKit per l'Action Ring trasparente.
# La modifica è idempotente e fa un backup del file Swift.
set -euo pipefail
cd "$(dirname "$0")/.."
FILE="macos/Runner/MainFlutterWindow.swift"
[[ -f "$FILE" ]] || {
  echo "GlassRing: manca $FILE, esegui flutter create --platforms=macos ."
  exit 1
}

python3 - <<'PY'
from pathlib import Path
from datetime import datetime

file = Path("macos/Runner/MainFlutterWindow.swift")
code = file.read_text(encoding="utf-8")
marker = "// GlassRing: canale per la finestra Action Ring"
if marker in code:
    print("[GlassRing] Canale overlay AppKit già presente.")
    raise SystemExit(0)

anchor = "RegisterGeneratedPlugins(registry: flutterViewController)"
if anchor not in code:
    raise SystemExit(
        "MainFlutterWindow.swift personalizzato: impossibile trovare "
        "RegisterGeneratedPlugins. Nessuna modifica eseguita."
    )

folder = Path(".glassring-backups")
folder.mkdir(exist_ok=True)
backup = folder / f"MainFlutterWindow.swift.overlay-{datetime.now():%Y%m%d%H%M%S}"
backup.write_text(code, encoding="utf-8")

# Il canale non sostituisce la configurazione Xcode o gli altri MethodChannel.
# Registra soltanto due operazioni native per la trasparenza dell'NSWindow.
insert = '''
    // GlassRing: canale per la finestra Action Ring
    let glassRingWindowChannel = FlutterMethodChannel(
      name: "glassring/window",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    glassRingWindowChannel.setMethodCallHandler { [weak self] call, result in
      guard let window = self else {
        result(FlutterError(code: "WINDOW_MISSING", message: "Finestra non disponibile", details: nil))
        return
      }

      switch call.method {
      case "mostraOverlay":
        // Il Ring occupa solo 640x640 punti sopra tutte le app.
        // NSWindow non opaca permette la trasparenza reale del widget Flutter.
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .floating
        window.collectionBehavior.insert(.fullScreenAuxiliary)
        result(nil)

      case "mostraDashboard":
        // Ripristina la normale finestra macOS con barra del titolo nativa.
        window.level = .normal
        window.isOpaque = true
        window.backgroundColor = NSColor(
          calibratedRed: 23.0 / 255.0,
          green: 72.0 / 255.0,
          blue: 158.0 / 255.0,
          alpha: 1.0
        )
        window.hasShadow = true
        result(nil)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
'''
code = code.replace(anchor, anchor + insert, 1)
file.write_text(code, encoding="utf-8")
print(f"[GlassRing] Finestra trasparente configurata; backup: {backup}")
PY
