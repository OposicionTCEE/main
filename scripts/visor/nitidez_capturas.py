#!/usr/bin/env python3
"""Nitidez de la Mesa en capturas de pantalla del usuario (VISOR.md §9, «Nitidez»). Desde la 0.19.2.

Para cada captura (PNG, de una página del PDF dado), busca la escala y el sitio que mejor casan con lo que dibuja PDFium
(plantilla de OpenCV) y da tres medidas sobre la tinta (píxeles < 200 de gris):
  medios/tinta   grises de borde (80–199) por cada píxel de tinta: más = más borroso o letras más finas
  grad/tinta     cambio medio entre píxeles vecinos por píxel de tinta: más = más nítido
  oscuros/tinta  píxeles < 80 por cada píxel de tinta: más = letras más negras
Las compara con PDFium solo a esa escala y con PDFium más una pasada de suavizado lineal a medio píxel (lo que hacían la 0.19
y la 0.19.1). Si la captura es del visor de PDFium y casa con «PDFium solo», la app no emborrona nada; si casa con la pasada,
sí. Con una del visor de Apple, la distancia a «PDFium solo» es lo que separa a los dos motores.

Uso, con el Python del sistema (numpy, OpenCV, Pillow) y el pypdfium2 con el PDFium de la app (pdfium_nube.sh, /tmp/venv-pdfium):
  python3 scripts/visor/nitidez_capturas.py PDF PÁGINA ESCALA_APROX CAPTURA.png [CAPTURA.png …]
PÁGINA empieza en 1; ESCALA_APROX = zoom × píxeles por punto de la pantalla (las líneas «nitidez» del registro lo dicen).
Los PDF del usuario no van a git: se usan desde la copia del corpus de la sesión.
"""
import glob
import sys

sys.path.insert(0, (glob.glob('/tmp/venv-pdfium/lib/python3*/site-packages') or [''])[0])
import cv2  # noqa: E402
import numpy as np  # noqa: E402
import pypdfium2 as pdfium  # noqa: E402
from PIL import Image  # noqa: E402


def medidas(g):
    tinta = max((g < 200).mean(), 1e-9)
    medios = ((g >= 80) & (g < 200)).mean()
    grad = np.abs(np.diff(g, axis=1)).mean() + np.abs(np.diff(g, axis=0)).mean()
    return medios / tinta, grad / tinta, (g < 80).mean() / tinta


def dibujar(pagina, escala):
    return np.asarray(pagina.render(scale=escala, draw_annots=True).to_pil().convert('L')).astype(np.float32)


def casar(pagina, plantilla, desde, hasta, paso):
    mejor = (-2.0, None, None)
    for s in np.arange(desde, hasta + 1e-9, paso):
        r = dibujar(pagina, s)
        if r.shape[0] < plantilla.shape[0] or r.shape[1] < plantilla.shape[1]:
            continue
        _, v, _, pos = cv2.minMaxLoc(cv2.matchTemplate(r, plantilla, cv2.TM_CCOEFF_NORMED))
        if v > mejor[0]:
            mejor = (v, s, pos)
    return mejor


def main():
    if len(sys.argv) < 5:
        sys.exit(__doc__)
    pdf, num, aprox = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
    pagina = pdfium.PdfDocument(pdf)[num - 1]
    print(f'PDFium {pdfium.PDFIUM_INFO}; {pdf}, página {num}')
    for ruta in sys.argv[4:]:
        cap = np.asarray(Image.open(ruta).convert('L')).astype(np.float32)
        v, s, pos = casar(pagina, cap, aprox - 0.15, aprox + 0.15, 0.02)
        if s is None:
            print(f'{ruta}: no casa con la página a ninguna escala entre {aprox - 0.15:.2f} y {aprox + 0.15:.2f}')
            continue
        v, s, pos = casar(pagina, cap, s - 0.02, s + 0.02, 0.002)
        x, y = pos
        h, w = cap.shape
        r = dibujar(pagina, s)
        solo = r[y:y + h, x:x + w]
        pasada = cv2.warpAffine(r, np.float32([[1, 0, 0.5], [0, 1, 0.5]]), (r.shape[1], r.shape[0]),
                                flags=cv2.INTER_LINEAR, borderValue=255)[y:y + h, x:x + w]
        print(f'{ruta}: escala {s:.3f}, en ({x}, {y}), parecido {v:.3f}' + ('' if v > 0.85 else ' (casa mal: no fiarse)'))
        for nombre, g in (('captura', cap), ('PDFium solo', solo), ('PDFium + pasada', pasada)):
            a, b, c = medidas(g)
            print(f'  {nombre:16s} medios/tinta {a:.3f}  grad/tinta {b:4.0f}  oscuros/tinta {c:.3f}')


if __name__ == '__main__':
    main()
