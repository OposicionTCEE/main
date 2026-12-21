#!/usr/bin/env python3
"""0.50: ida y vuelta de guardar con el visor propio (VISOR.md §8), en la nube.

Las marcas como las manda la página con el visor propio (en el espacio del PDF, I3) se guardan con scripts/mesa_guardar.py
en una copia «(copia Mesa)» de un PDF de prueba (una página normal, una girada 90° y otra con la MediaBox desplazada), como
hace MesaLectura.guardar, y se vuelven a leer con la copia en Python de LectorMarcas (casos_marcas.leer y juntar, con la
versión de PDFium de las pruebas): mismo id, tipo, color, renglones y comentario; las borradas, fuera; la de dos páginas, una
sola marca; un subrayado del PDF sin /NM pasado a resaltado, con su id de respaldo; y el original, intacto.

Este script va con un Python que tenga PyMuPDF (el de mesa_guardar.py); para leer, lanza el que tenga pypdfium2:
  python3 scripts/visor/ida_vuelta_guardar.py --pdfium /tmp/venv-pdfium/bin/python [--carpeta /tmp/ida-vuelta]
"""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

import pymupdf

AQUI = os.path.dirname(os.path.abspath(__file__))
GUARDAR = os.path.join(os.path.dirname(AQUI), "mesa_guardar.py")
fallos = []

# lo que lee la copia de LectorMarcas (se lanza con el Python de pypdfium2, sin el directorio actual en sys.path)
LEER = r"""
import json, sys
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import pypdfium2 as pdfium
import casos_marcas as cm
pdf = pdfium.PdfDocument(sys.argv[2])
sueltas = []
for k in range(len(pdf)):
    p = pdf[k]
    sueltas += cm.leer(p.raw, k + 1)
    p.close()
pdf.close()
print(json.dumps(cm.juntar(sueltas)))
"""


def comprobar(cond, texto):
    print(("  ✓ " if cond else "  ✗ ") + texto)
    if not cond:
        fallos.append(texto)


def en_mupdf(pagina, x0, y0, x1, y1):
    """Un recuadro del espacio del PDF en las coordenadas de PyMuPDF (como mesa_guardar.zona)"""
    r = pymupdf.Rect(x0, y0, x1, y1) * pagina.transformation_matrix
    r.normalize()
    return r


def crear(ruta):
    """Tres páginas (normal, girada 90° y con la MediaBox desplazada) con marcas de otro programa: un subrayado sin /NM en la
    1, un resaltado con /NM «h-2» en la 2 y un trazo a mano sin /NM en la 3"""
    doc = pymupdf.open()
    for _ in range(3):
        doc.new_page(width=612, height=792)
    paginas = [doc[k] for k in range(3)]       # una anotación solo vale mientras viva su página
    paginas[1].set_rotation(90)
    paginas[2].set_mediabox(pymupdf.Rect(50, 50, 662, 842))
    for p in paginas:
        p.insert_text(en_mupdf(p, 100, 700, 300, 712).bl, "El canal del tipo de interés afecta a la inversión", fontsize=11)
    a = paginas[0].add_underline_annot(quads=[en_mupdf(paginas[0], 100, 650, 250, 662).quad])
    a.set_colors(stroke=(0.86, 0.2, 0.15))
    a.update()
    doc.xref_set_key(a.xref, "NM", "null")
    b = paginas[1].add_highlight_annot(quads=[en_mupdf(paginas[1], 100, 600, 220, 612).quad])
    b.update()
    doc.xref_set_key(b.xref, "NM", pymupdf.get_pdf_str("h-2"))
    trazo = [tuple(pymupdf.Point(x, y) * paginas[2].transformation_matrix) for x, y in ((200, 300), (230, 330), (260, 340))]
    tinta = paginas[2].add_ink_annot([trazo])
    tinta.update()
    doc.xref_set_key(tinta.xref, "NM", "null")
    doc.save(ruta)
    doc.close()


def leer(python, ruta):
    r = subprocess.run([python, "-I", "-c", LEER, AQUI, ruta], capture_output=True, text=True, timeout=120)
    if r.returncode != 0:
        sys.exit("No se han podido leer las marcas con pypdfium2:\n" + r.stderr[-2000:])
    return {m["id"]: m for m in json.loads(r.stdout)}


def cerca(lineas, esperadas, e=0.6):
    """Los renglones leídos (página, (x0, y0, x1, y1)) frente a los mandados ({pagina, x, y, ancho, alto}), con un margen"""
    if len(lineas) != len(esperadas):
        return False
    for (p, cj), l in zip(sorted(lineas, key=lambda x: (x[0], -x[1][1])), sorted(esperadas, key=lambda l: (l["pagina"], -l["y"]))):
        quiero = (l["x"], l["y"], l["x"] + l["ancho"], l["y"] + l["alto"])
        if p != l["pagina"] or any(abs(a - b) > e for a, b in zip(cj, quiero)):
            return False
    return True


def main():
    a = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    a.add_argument("--pdfium", required=True, help="el Python con pypdfium2 (el de las pruebas de casos_marcas.py)")
    a.add_argument("--carpeta", default="")
    args = a.parse_args()
    carpeta = args.carpeta or tempfile.mkdtemp(prefix="ida-vuelta-")
    os.makedirs(carpeta, exist_ok=True)
    original = os.path.join(carpeta, "Tema de prueba.pdf")
    copia = os.path.join(carpeta, "Tema de prueba (copia Mesa).pdf")
    crear(original)
    huella = hashlib.sha256(open(original, "rb").read()).hexdigest()
    antes = leer(args.pdfium, original)
    subrayado = next((i for i, m in antes.items() if m["clase"] == "Underline"), None)
    tinta = next((i for i, m in antes.items() if m["clase"] == "Ink"), None)
    comprobar(subrayado and subrayado.startswith("p1-Underline-") and tinta and tinta.startswith("p3-Ink-") and "h-2" in antes,
              f"las marcas del PDF de prueba, con sus ids (de respaldo las que no tienen /NM): {sorted(antes)}")

    # lo que mandaría la página con el visor propio (mesa.js, paraGuardar), en el espacio del PDF
    L = lambda p, x, y, w, h: {"pagina": p, "x": x, "y": y, "ancho": w, "alto": h}
    poner = [
        {"id": "n-1", "tipo": "resaltado", "color": "#F2C94C", "comentario": "hola", "texto": "", "tamano": 0,
         "lineas": [L(1, 100, 700, 200, 12), L(1, 100, 686, 150, 12)]},
        {"id": "n-2", "tipo": "tachado", "color": "#E03131", "comentario": "", "texto": "", "tamano": 0,
         "lineas": [L(3, 120, 400, 100, 10)]},
        {"id": "n-3", "tipo": "mensaje", "color": "#D6336C", "comentario": "Mensaje para un agente [3.B.15]: revisar este canal",
         "texto": "", "tamano": 0, "lineas": [L(2, 100, 500, 80, 12)]},
        {"id": "n-4", "tipo": "subrayado", "color": "#2B8A3E", "comentario": "", "texto": "", "tamano": 0,
         "lineas": [L(1, 300, 100, 200, 12), L(2, 72, 760, 120, 12)]},
        {"id": subrayado, "tipo": "resaltado", "color": "#6FCF97", "comentario": "ahora resaltado", "texto": "", "tamano": 0,
         "lineas": [L(1, 100, 650, 150, 12)]},
    ]
    quitar = ["h-2", tinta]
    shutil.copyfile(original, copia)          # MesaLectura.guardar: la copia junto al original, que no se toca
    encargo = os.path.join(carpeta, "encargo.json")
    with open(encargo, "w", encoding="utf-8") as f:
        json.dump({"pdf": copia, "poner": poner, "quitar": quitar}, f, ensure_ascii=False)
    r = subprocess.run([sys.executable, "-I", GUARDAR, encargo], capture_output=True, text=True, timeout=300)
    respuesta = json.loads((r.stdout.strip().splitlines() or ["{}"])[-1])
    comprobar(respuesta.get("ok") and respuesta.get("incremental") and respuesta.get("puestas") == 5 and respuesta.get("quitadas") == 2,
              f"mesa_guardar.py guarda en la copia, al final del fichero: {respuesta}")
    comprobar(hashlib.sha256(open(original, "rb").read()).hexdigest() == huella, "el original, intacto")
    with open(original, "rb") as f1, open(copia, "rb") as f2:
        a1, a2 = f1.read(), f2.read()
    comprobar(len(a2) > len(a1) and a2.startswith(a1), "la copia empieza con el original tal cual: lo nuevo va al final")

    despues = leer(args.pdfium, copia)
    m1, m2, m3, m4, m5 = (despues.get(i) for i in ("n-1", "n-2", "n-3", "n-4", subrayado))
    comprobar(m1 and m1["clase"] == "Highlight" and m1["color"] == "#F2C94C" and m1["comentario"] == "hola"
              and cerca(m1["lineas"], poner[0]["lineas"]),
              f"un resaltado nuevo de dos renglones, como se mandó: {m1 and (m1['clase'], m1['color'], m1['lineas'])}")
    comprobar(m2 and m2["clase"] == "StrikeOut" and m2["color"] == "#E03131" and cerca(m2["lineas"], poner[1]["lineas"]),
              f"un tachado en la página con la MediaBox desplazada, en su sitio: {m2 and m2['lineas']}")
    comprobar(m3 and m3["clase"] == "Highlight" and m3["color"] == "#D6336C"
              and m3["comentario"].startswith("Mensaje para un agente [3.B.15]:") and cerca(m3["lineas"], poner[2]["lineas"]),
              f"un mensaje para un agente en la página girada, en su sitio: {m3 and m3['lineas']}")
    comprobar(m4 and m4["clase"] == "Underline" and m4["color"] == "#2B8A3E" and cerca(m4["lineas"], poner[3]["lineas"]),
              f"un subrayado de dos páginas: una sola marca al leerlo: {m4 and m4['lineas']}")
    comprobar(m5 and m5["clase"] == "Highlight" and m5["color"] == "#6FCF97" and m5["comentario"] == "ahora resaltado"
              and cerca(m5["lineas"], poner[4]["lineas"]),
              f"el subrayado sin /NM pasado a resaltado, con el mismo id (el de respaldo): {m5 and (m5['clase'], m5['lineas'])}")
    comprobar("h-2" not in despues and tinta not in despues and len(despues) == 5,
              f"las borradas, fuera (también el trazo a mano sin /NM): {sorted(despues)}")

    print(f"\nPDF en {carpeta}")
    if fallos:
        print("\nFallos:")
        for f in fallos:
            print(f"  ✗ {f}")
        sys.exit(1)
    print("\nTodo bien.")


if __name__ == "__main__":
    main()
