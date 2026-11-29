#!/usr/bin/env python3
"""Genera risorse dei mouse con sfondo trasparente dal concept ufficiale.

Le immagini appartengono alla direzione grafica del progetto, non sono
fotografie del prodotto garantite né prova di connessione hardware.

Requisiti: pip install Pillow opencv-python-headless numpy
Esecuzione: python3 tools/genera_immagini_mouse.py
"""
from pathlib import Path
from PIL import Image, ImageEnhance
import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SORGENTE = ROOT / "assets" / "glassring-official-concept.jpg"
DESTINAZIONE = ROOT / "assets" / "devices"

# Coordinate verificate sul concept originale 1585 x 992.
# Il primo rettangolo include il mouse, il secondo è l'area di inizializzazione
# di GrabCut all'interno del ritaglio.
MODELLI = {
    "mx_master_2s": ((970, 203, 1170, 432), (6, 8, 194, 223)),
    "mx_master_3s": ((686, 802, 793, 937), (20, 13, 96, 125)),
    "mx_anywhere_3": ((965, 802, 1086, 940), (10, 5, 111, 132)),
    "mx_vertical": ((1222, 795, 1350, 944), (14, 10, 111, 132)),
}

def genera():
    immagine = Image.open(SORGENTE).convert("RGB")
    if immagine.size != (1585, 992):
        raise RuntimeError(
            f"Il concept ha dimensioni {immagine.size}: "
            "controllare coordinate prima della generazione."
        )
    DESTINAZIONE.mkdir(parents=True, exist_ok=True)
    for nome, (ritaglio, rettangolo) in MODELLI.items():
        rgb = np.asarray(immagine.crop(ritaglio))
        altezza, larghezza = rgb.shape[:2]
        x, y, w, h = rettangolo
        r = (max(1, x), max(1, y),
             min(w, larghezza - x - 2), min(h, altezza - y - 2))
        maschera = np.zeros((altezza, larghezza), np.uint8)
        sfondo = np.zeros((1, 65), np.float64)
        primo_piano = np.zeros((1, 65), np.float64)
        cv2.grabCut(cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR), maschera,
                    r, sfondo, primo_piano, 10, cv2.GC_INIT_WITH_RECT)

        alfa = np.where(
            (maschera == cv2.GC_FGD) | (maschera == cv2.GC_PR_FGD),
            255, 0
        ).astype(np.uint8)
        # Manteniamo soltanto la silhouette principale del dispositivo.
        numero, etichette, stats, _ = cv2.connectedComponentsWithStats(
            alfa, connectivity=8
        )
        if numero > 1:
            principale = 1 + np.argmax(stats[1:, cv2.CC_STAT_AREA])
            alfa = (etichette == principale).astype(np.uint8) * 255

        alfa = cv2.morphologyEx(alfa, cv2.MORPH_CLOSE,
                                np.ones((3, 3), np.uint8))
        alfa = cv2.GaussianBlur(alfa, (3, 3), .55)
        rgba = Image.fromarray(np.dstack((rgb, alfa)), "RGBA")
        limite = rgba.getbbox()
        if limite is None:
            raise RuntimeError(f"Nessun dispositivo isolato per {nome}")
        rgba = rgba.crop(limite)
        rgba.thumbnail((260, 330), Image.Resampling.LANCZOS)
        rgba = ImageEnhance.Sharpness(rgba).enhance(1.2)
        # PNG indicizzato e trasparente: app più leggera, senza sfondi quadrati.
        ridotto = rgba.quantize(colors=128, method=Image.Quantize.FASTOCTREE,
                               dither=Image.Dither.NONE)
        percorso = DESTINAZIONE / f"{nome}.png"
        ridotto.save(percorso, optimize=True)
        print(f"{nome}: {percorso.stat().st_size} byte")

if __name__ == "__main__":
    genera()
