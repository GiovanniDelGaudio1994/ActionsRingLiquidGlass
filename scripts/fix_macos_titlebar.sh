#!/usr/bin/env bash
# GlassRing Studio — ripristina una barra del titolo macOS standard.
# Conserva i tre pulsanti nativi rosso/giallo/verde e la normale
# possibilità di trascinare, minimizzare e massimizzare la finestra.
set -euo pipefail

cd "$(dirname "$0")/.."
SWIFT="macos/Runner/MainFlutterWindow.swift"
[[ -f "$SWIFT" ]] || {
  echo "[GlassRing] File nativo mancante: $SWIFT" >&2
  echo "Esegui flutter create --platforms=macos . se non hai ancora generato macos/" >&2
  exit 1
}

python3 - <<'PY'
from pathlib import Path
import re

p = Path("macos/Runner/MainFlutterWindow.swift")
source = p.read_text(encoding="utf-8")

# Se il progetto ha già il nostro blocco, lo lasciamo invariato.
marker = "// GlassRing: barra del titolo macOS standard"
if marker in source:
    print("[GlassRing] Barra macOS già configurata.")
    raise SystemExit(0)

# Non sostituiamo completamente MainFlutterWindow: potrebbe contenere
# canali Flutter o modifiche personalizzate dell'utente.
match = re.search(r"(?m)^(\s*)self\.setFrame\(windowFrame,\s*display:\s*true\)\s*$", source)
if match is None:
    raise SystemExit(
        "[GlassRing] Struttura MainFlutterWindow.swift non riconosciuta; "
        "nessuna modifica automatica effettuata."
    )

indent = match.group(1)
config = (
    f"\n{indent}{marker}\n"
    f"{indent}self.titlebarAppearsTransparent = false\n"
    f"{indent}self.titleVisibility = .visible\n"
    f"{indent}self.styleMask.remove(.fullSizeContentView)\n"
)

# In caso di override preesistenti evita configurazioni contraddittorie:
# dopo questo punto è sempre il blocco GlassRing a stabilire lo stile.
backup_folder = Path(".glassring-backups")
backup_folder.mkdir(exist_ok=True)
backup = backup_folder / "MainFlutterWindow.swift.before-titlebar"
if not backup.exists():
    backup.write_text(source, encoding="utf-8")
source = source[:match.end()] + config + source[match.end():]
p.write_text(source, encoding="utf-8")
print(f"[GlassRing] Barra nativa standard attivata; backup: {backup}")
PY
