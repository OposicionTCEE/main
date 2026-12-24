#!/usr/bin/env python3
"""0.57 (F6): los dos caminos de guardar las marcas de la Mesa dan el mismo PDF (main/VISOR.md §10b y §8).

Hace los mismos encargos con scripts/mesa_guardar.py (PyMuPDF) y con la herramienta en C, tcee-guardar (app/mac/MuPDF, sobre
el MuPDF de PyMuPDF), cada uno en su copia de unos PDF de prueba (páginas normales, giradas 90°, 180° y 270°, con la MediaBox
desplazada y con la CropBox más pequeña; marcas de otro programa con /NM y sin él, una nota con respuesta, un PDF dañado que
no admite añadir al final) y en varias vueltas seguidas: las seis clases de la Mesa (resaltado, subrayado, tachado, mensaje,
nota de 20 × 20 y cuadro de texto que crece hacia abajo), ids con tildes, con letras de más de 255 y con paréntesis, una
marca de dos páginas, rehacer una de otro programa (conserva su autor y su fecha), borrar por /NM y por el id de respaldo,
mover una nota y cambiarle el comentario. Como la app, si la herramienta contesta «usar-python», lo repite con Python.
Desde la 0.61, también lo escrito a mano (tipo trazo, una anotación Ink): en las cinco páginas (normal, girada 90°, 180° y
270°, con la MediaBox desplazada y con la CropBox más pequeña), uno y varios trazos, un trazo de un solo punto, uno de 500 y
una marca con 10 000 puntos justos, grosores y opacidades (y sin ellos: los de siempre), sin color, un id con letras de más de
255, rehacer (otro sitio, color, grosor y opacidad; en otra página; una marca de otro programa rehecha a mano, que conserva su
autor y su fecha), borrar por /NM y por el id de respaldo, en el PDF dañado y los trazos mal escritos (sin puntos, más de
10 000, un punto mal escrito, un grosor o una opacidad raros), que los dos caminos rechazan («trazo») sin tocar el PDF.

Compara, vuelta a vuelta: la respuesta; los bytes del original, intactos al principio; todos los objetos del PDF, con sus
flujos tal cual (comprimidos) y descomprimidos, salvo las fechas de ahora (/M y /CreationDate) y el /ID (que MuPDF cambia al azar al guardar, en el final y en los
flujos XRef); y, con
PDFium, el dibujo de cada página tal cual (sin la Mesa) y las marcas como las lee la Mesa: en la nube con pypdfium2
(--pdfium, el Python de scripts/visor/pdfium_nube.sh, y casos_marcas.py) y en el Mac con el programa de las pruebas del
visor (--visor, «pruebas-visor --comparar-pdf a b»: MotorPDFium.dibujoTalCual y LectorMarcas). Lo lanza scripts/instalar_app.sh
al instalar: si algo no sale igual, la app sigue guardando con Python.

Uso (con el Python que tenga PyMuPDF, el de ~/.tcee/mesa):
  python scripts/visor/guardar_dos_caminos.py --c tcee-guardar [--pdfium PYTHON | --visor pruebas-visor | --sin-dibujo]
                                              [--carpeta DIR] [--corpus DIR]   (además, unas marcas en cada PDF de DIR; solo cuenta)
Desde la 0.60, --sin-dibujo: solo los objetos, sin PDFium. Lo usa scripts/instalar_mupdf_ios.sh, que prueba en el Mac el MuPDF
fabricado desde sus fuentes para el iPad y no tiene el programa de las pruebas del visor: si todos los objetos y sus flujos son
iguales, el dibujo también lo es (el de la herramienta del Mac ya se comparó con PDFium al instalar la app).
Última línea: «Guardar por los dos caminos: A de T iguales (…)»; código de salida 0 si todo sale igual.
"""
import argparse
import glob
import hashlib
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile

import pymupdf

AQUI = os.path.dirname(os.path.abspath(__file__))
GUARDAR = os.path.join(os.path.dirname(AQUI), "mesa_guardar.py")
FECHA_VIEJA = "D:20200102030405Z"          # las de las marcas «de otro programa»: esas sí tienen que seguir iguales

# lo que dibuja y lee pypdfium2 (en la nube): el dibujo de cada página tal cual y las marcas como las lee la Mesa
LEER_PDFIUM = r"""
import hashlib, json, sys
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1])
import pypdfium2 as pdfium
import casos_marcas as cm
pdf = pdfium.PdfDocument(sys.argv[2])
dibujos, sueltas = [], []
for k in range(len(pdf)):
    p = pdf[k]
    img = p.render(scale=1.5, draw_annots=True).to_pil()
    dibujos.append(hashlib.sha256(img.tobytes()).hexdigest())
    sueltas += cm.leer(p.raw, k + 1)
    p.close()
pdf.close()
print(json.dumps({"dibujos": dibujos, "marcas": cm.juntar(sueltas)}))
"""

resultados = []


def comprobar(cond, texto):
    resultados.append(bool(cond))
    print(("  ✓ " if cond else "  ✗ ") + texto)
    return bool(cond)


def en_mupdf(pagina, x0, y0, x1, y1):
    r = pymupdf.Rect(x0, y0, x1, y1) * pagina.transformation_matrix
    r.normalize()
    return r


def crear(ruta):
    """Cinco páginas: normal; girada 90°; la MediaBox desplazada; girada 270° con la CropBox más pequeña; girada 180°.
    En la 1, marcas «de otro programa»: un resaltado con /NM, autor y fecha; otro sin /NM; una nota con /NM y relleno; un
    resaltado con una respuesta (/IRT) y su ventanita; un cuadro de texto con fondo y un trazo a mano"""
    doc = pymupdf.open()
    for _ in range(5):
        doc.new_page(width=612, height=792)
    pags = [doc[k] for k in range(5)]
    pags[1].set_rotation(90)
    pags[2].set_mediabox(pymupdf.Rect(20, 30, 632, 822))
    pags[3].set_rotation(270)
    pags[3].set_cropbox(pymupdf.Rect(30, 40, 560, 750))
    pags[4].set_rotation(180)
    for p in pags:
        for i, y in enumerate((700, 680, 660, 640)):
            p.insert_text(en_mupdf(p, 100, y, 300, y + 12).bl, "Línea %d del texto de prueba, con tildes: canción" % (i + 1),
                          fontsize=11)
    p = pags[0]
    a = p.add_highlight_annot(en_mupdf(p, 100, 300, 200, 314))
    a.set_info(content="de Acrobat", title="Marcelo Pérez")
    a.update()
    doc.xref_set_key(a.xref, "NM", pymupdf.get_pdf_str("acrobat-123"))
    doc.xref_set_key(a.xref, "CreationDate", pymupdf.get_pdf_str(FECHA_VIEJA))
    b = p.add_highlight_annot(en_mupdf(p, 100, 400, 200, 414))
    b.update()
    doc.xref_set_key(b.xref, "NM", "null")
    n = p.add_text_annot(pymupdf.Point(400, 200) * p.transformation_matrix, "nota ajena", icon="Note")
    n.set_colors(stroke=(1, 0.76, 0))
    n.update()
    doc.xref_set_key(n.xref, "NM", pymupdf.get_pdf_str("nota-ajena"))
    doc.xref_set_key(n.xref, "IC", "[0.9 0.9 0.2]")
    c = p.add_highlight_annot(en_mupdf(p, 100, 500, 220, 514))
    c.set_info(content="con respuesta")
    c.set_popup(pymupdf.Rect(300, 100, 450, 200))
    c.update()
    doc.xref_set_key(c.xref, "NM", pymupdf.get_pdf_str("con-respuesta"))
    r = p.add_text_annot(pymupdf.Point(250, 250) * p.transformation_matrix, "una respuesta", icon="Comment")
    r.update()
    doc.xref_set_key(r.xref, "IRT", "%d 0 R" % c.xref)
    doc.xref_set_key(r.xref, "NM", pymupdf.get_pdf_str("la-respuesta"))
    caja = p.add_freetext_annot(en_mupdf(p, 300, 400, 420, 430), "caja vieja", fontsize=11, fontname="helv",
                                text_color=(0, 0, 0.6), fill_color=(1, 1, 0.8))
    caja.update()
    doc.xref_set_key(caja.xref, "NM", pymupdf.get_pdf_str("caja-vieja"))
    trazo = [tuple(pymupdf.Point(x, y) * p.transformation_matrix) for x, y in ((200, 150), (230, 180), (260, 190))]
    t = p.add_ink_annot([trazo])
    t.update()
    doc.save(ruta)
    doc.close()


def danado(origen, ruta):
    """El mismo PDF con el xref roto: MuPDF lo repara al abrirlo y ya no deja añadir al final (se guarda entero)"""
    datos = open(origen, "rb").read()
    i = datos.rfind(b"startxref")
    datos = datos[:i] + b"startxref\n999999\n%%EOF\n"
    open(ruta, "wb").write(datos)


def linea(pagina, x, y, ancho=120, alto=12):
    return {"pagina": pagina, "x": x, "y": y, "ancho": ancho, "alto": alto}


def respaldo(ruta, pno, clase, cerca):
    """El id de respaldo (como lo da la Mesa) de la anotación de esa clase más cerca de un punto del espacio de PyMuPDF"""
    doc = pymupdf.open(ruta)
    pagina = doc[pno - 1]
    mejor = None
    for a in pagina.annots():
        if a.type[1] != clase:
            continue
        t, v = doc.xref_get_key(a.xref, "Rect")
        x0, y0, x1, y1 = [float(x) for x in v.strip("[] ").split()]
        r = (min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1))
        d = abs(a.rect.x0 - cerca[0]) + abs(a.rect.y0 - cerca[1])
        if mejor is None or d < mejor[0]:
            mejor = (d, "p%d-%s-%s" % (pno, clase, ",".join("%.1f" % (v + 0.0) for v in r)))
    doc.close()
    return mejor[1] if mejor else "p%d-%s-0,0,0,0" % (pno, clase)


def vueltas(ruta):
    texto_largo = ("Un cuadro con un texto bastante largo, para que no quepa en una línea y crezca hacia abajo: así se ve "
                   "que la medida de PyMuPDF sale igual, con eñes, tildes (canción, acción) y el euro €.\nSegundo párrafo.")
    v1 = {"poner": [
        {"id": "m-1", "tipo": "resaltado", "color": "#F2C94C", "comentario": "Comentario: á é ñ «» (paréntesis) \\ barra",
         "lineas": [linea(1, 100, 700), linea(1, 100, 680, 180)]},
        {"id": "m-sub", "tipo": "subrayado", "color": "#6FCF97", "lineas": [linea(1, 100, 660)]},
        {"id": "m-tach", "tipo": "tachado", "lineas": [linea(1, 100, 640)]},
        {"id": "m-msg", "tipo": "mensaje", "comentario": "Mensaje para un agente [3.A.43]: revisar", "lineas": [linea(1, 300, 700)]},
        {"id": "m-enc", "tipo": "encargo", "comentario": "Encargo antiguo", "lineas": [linea(1, 300, 680)]},
        {"id": "m-dos", "tipo": "resaltado", "color": "#E03131", "lineas": [linea(1, 100, 600), linea(2, 100, 700)]},
        {"id": "m-texto", "tipo": "texto", "texto": texto_largo, "tamano": 14, "lineas": [linea(2, 120, 500, 200, 20)]},
        {"id": "m-texto2", "tipo": "texto", "texto": "Corto", "color": "#ff0000", "lineas": [linea(1, 350, 300, 80, 14)]},
        {"id": "m-texto3", "tipo": "texto", "texto": "", "tamano": 10.5, "lineas": [linea(3, 120, 400, 100, 14)]},
        {"id": "nota-p3", "tipo": "nota", "comentario": "Nota en la página desplazada", "lineas": [linea(3, 200, 500, 20, 20)]},
        {"id": "nota-p4", "tipo": "nota", "color": "#56CCF2", "lineas": [linea(4, 150, 600, 20, 20)]},
        {"id": "m-p5", "tipo": "resaltado", "lineas": [linea(5, 100, y) for y in (700, 680, 660, 640)]},
        {"id": "m-p4", "tipo": "subrayado", "lineas": [linea(4, 100, 700)]},
        {"id": "m-ñandú", "tipo": "resaltado", "lineas": [linea(2, 100, 680)]},
        {"id": "m-€uro 😀", "tipo": "tachado", "color": "#1971C2", "lineas": [linea(2, 100, 660)]},
        {"id": "m-(par)\\x", "tipo": "subrayado", "lineas": [linea(3, 100, 700)]},
        {"id": "  m-espacios\t", "tipo": "resaltado", "lineas": [linea(3, 100, 680)]},
        {"id": "acrobat-123", "tipo": "resaltado", "color": "#6FCF97", "comentario": "rehecha", "lineas": [linea(1, 100, 480)]},
        {"id": "m-fuera", "tipo": "resaltado", "lineas": [linea(9, 100, 700)]},
        {"id": "", "tipo": "resaltado", "lineas": [linea(1, 100, 700)]},
        "no es una marca",
    ], "quitar": []}

    def v2(r):
        return {"quitar": ["m-1", respaldo(r, 1, "Highlight", (100, 392)), "no-existe", "con-respuesta"],
                "poner": [
                    {"id": "nota-p3", "tipo": "nota", "comentario": "movida y con otro comentario",
                     "lineas": [linea(3, 260, 450, 20, 20)]},
                    {"id": "nota-ajena", "tipo": "nota", "comentario": "comentada en la Mesa", "lineas": [linea(1, 420, 560, 20, 20)]},
                    {"id": "m-ñandú", "tipo": "resaltado", "color": "#9B59B6", "lineas": [linea(2, 100, 640)]},
                    {"id": "m-texto2", "tipo": "texto", "texto": "Cambiado\ny en dos líneas", "tamano": 12,
                     "lineas": [linea(1, 350, 300, 80, 14)]},
                ]}

    v3 = {"poner": [{"id": "caja-vieja", "tipo": "otra", "comentario": "de otro programa", "lineas": []}], "quitar": []}
    v4 = {"poner": [{"id": "no-esta", "tipo": "otra", "comentario": "nada"}], "quitar": ["tampoco"]}
    return [("las seis clases y los ids raros", lambda r: v1), ("borrar, rehacer y mover", v2),
            ("una marca de otro programa (va a Python)", lambda r: v3), ("nada que hacer", lambda r: v4)] + trazos()


def trazo(ident, pagina, puntos, **datos):
    """Una marca de lo escrito a mano (0.61) como la manda la Mesa: sus trazos y, en «lineas», la página y el recuadro"""
    xs = [p[0] for t in puntos for p in t]
    ys = [p[1] for t in puntos for p in t]
    marca = {"id": ident, "tipo": "trazo", "trazos": puntos, "comentario": "", "texto": "", "tamano": 0,
             "lineas": [linea(pagina, min(xs), min(ys), max(xs) - min(xs), max(ys) - min(ys))]}
    marca.update(datos)
    return marca


def trazos():
    """0.61: lo escrito a mano por los dos caminos, en el mismo PDF de las vueltas de antes"""
    onda = [[100 + k * 0.8, 400 + 30 * math.sin(k / 20)] for k in range(500)]
    diez_mil = [[[50 + k * 0.05, 100 + (k % 50)] for k in range(5000)], [[60 + k * 0.05, 200 + (k % 70) * 0.5] for k in range(5000)]]
    t1 = {"poner": [
        trazo("tcee-t1", 1, [[[150, 300], [200.5, 333.25], [260, 410]]], color="#1C1C1F", grosor=2.5, opacidad=1.0,
              comentario="A mano: canción «» (paréntesis) \\ barra"),
        trazo("tcee-t2", 2, [[[100, 500], [300, 505]], [[100, 520], [300, 525], [310, 540]], [[120, 560]]], color="#F2C94C",
              grosor=12, opacidad=0.4),                                   # girada 90°: el rotulador, tres trazos, uno de un punto
        trazo("tcee-t3", 3, [[[200, 600]]], color="#E03131"),            # la MediaBox desplazada: un punto, grosor y opacidad de siempre
        trazo("tcee-t4", 4, [[[100, 300], [100, 400]], [[150, 300], [250, 300]]], color="#1971C2", grosor=1.5,
              opacidad=0.75),                                             # girada 270° con la CropBox: dos rectas (recuadros sin ancho)
        trazo("tcee-t5", 5, [onda], color="#9B59B6", grosor=1),         # girada 180°: 500 puntos
        trazo("tcee-trazo-ñandú 😀", 1, [[[400, 100], [450.123456, 150.987654]]]),   # sin color: la tinta de siempre
        trazo("tcee-t-max", 3, diez_mil, color="#6FCF97", grosor=0.5),  # 10 000 puntos justos
        trazo("tcee-t-raro", 1, [[[-0.0, 10], [20, -0.0]], [[1e2, 2E1], [3, 4]]], grosor=3, opacidad=1),
        dict(trazo("tcee-t-dos", 2, [[[300, 200], [350, 250]]], color="#56CCF2"),
             lineas=[linea(2, 300, 200, 50, 50), linea(1, 300, 200, 50, 50)]),   # dos páginas: solo en la primera
        dict(trazo("tcee-t-fuera", 1, [[[1, 1], [2, 2]]]), lineas=[linea(9, 1, 1, 1, 1)]),   # fuera del PDF: no cuenta
        dict(trazo("tcee-t-sin", 1, [[[1, 1], [2, 2]]]), lineas=[]),                        # sin líneas: no cuenta
    ], "quitar": []}

    def t2(r):
        # uno propio y el de otro programa (de crear(), de (200, 150) a (260, 190) en el espacio del PDF), por su recuadro
        return {"quitar": ["tcee-t3", respaldo(r, 1, "Ink", (200, 792 - 190))],
                "poner": [
                    trazo("tcee-t1", 1, [[[160, 310], [210, 340], [215, 330]]], color="#E03131", grosor=4, opacidad=0.5,
                          comentario="rehecho"),                          # otro sitio, color, grosor y opacidad
                    trazo("tcee-t2", 3, [[[100, 500], [300, 505]]], color="#F2C94C", grosor=12, opacidad=0.4),   # a otra página
                    trazo("acrobat-123", 1, [[[100, 480], [200, 494]]], color="#1C1C1F"),   # de otro programa: su autor y su fecha
                ]}

    malos = [("sin puntos", {"trazos": [[[1, 1]], []]}),
             ("con más de 10 000 puntos", {"trazos": [[[1, 1]] * 6000, [[2, 2]] * 4001]}),
             ("con un punto mal escrito", {"trazos": [[[1, 1], [2, "3"]]]}),
             ("con un grosor raro", {"grosor": 0}),
             ("con una opacidad rara", {"opacidad": 1.5})]
    vueltas_malas = []
    for nombre, datos in malos:
        enc = {"poner": [{"id": "r-bien", "tipo": "resaltado", "lineas": [linea(1, 100, 700)]},
                         dict(trazo("tcee-mal", 1, [[[10, 10], [20, 20]]]), **datos)], "quitar": ["tcee-t1"]}
        vueltas_malas.append(("un trazo %s (no se guarda nada)" % nombre, lambda r, enc=enc: enc))
    return [("los trazos a mano", lambda r: t1), ("rehacer y borrar trazos", t2)] + vueltas_malas


def lanzar(programa, encargo, carpeta, nombre):
    fichero = os.path.join(carpeta, nombre)
    with open(fichero, "w", encoding="utf-8") as f:
        json.dump(encargo, f, ensure_ascii=False)
    r = subprocess.run(programa + [fichero], capture_output=True, text=True, timeout=300)
    lineas = [x for x in r.stdout.splitlines() if x.strip()]
    try:
        return json.loads(lineas[-1]) if lineas else {"ok": False, "codigo": "nada", "error": r.stderr[-300:]}
    except ValueError:
        return {"ok": False, "codigo": "no-json", "error": lineas[-1][:300]}


FECHAS = re.compile(rb"/(M|CreationDate)\s*\((D:[^)]*)\)|/(M|CreationDate)\s*<([0-9A-Fa-f]*)>")


def sin_fechas(texto):
    def cambio(m):
        clave = m.group(1) or m.group(3)
        valor = m.group(2) or b""
        if valor.startswith(FECHA_VIEJA.encode()):
            return m.group(0)
        return b"/" + clave + b"(FECHA)"
    return FECHAS.sub(cambio, texto)


def objetos(ruta):
    """Todos los objetos (sin las fechas de ahora) con sus flujos, y el final del fichero sin el /ID"""
    doc = pymupdf.open(ruta)
    res = {}
    for x in range(1, doc.xref_length()):
        try:
            o = doc.xref_object(x, compressed=True).encode("utf-8", "surrogateescape")
        except Exception as e:  # noqa: BLE001
            o = ("(no se lee: %s)" % e).encode()
        cosa = [re.sub(rb"/ID\s*\[[^\]]*\]", b"/ID[]", sin_fechas(o))]   # el /ID va también en los flujos XRef
        if doc.xref_is_stream(x):
            cosa.append(hashlib.sha256(doc.xref_stream_raw(x) or b"").hexdigest())
            try:
                cosa.append(hashlib.sha256(doc.xref_stream(x) or b"").hexdigest())
            except Exception:  # noqa: BLE001
                cosa.append("?")
        res[x] = cosa
    final = re.sub(rb"/ID\s*\[[^\]]*\]", b"/ID[]", doc.pdf_trailer(compressed=True).encode("utf-8", "surrogateescape"))
    paginas = doc.page_count
    doc.close()
    return res, sin_fechas(final), paginas


def dibujo_y_marcas(ruta, pdfium, visor, otra=None):
    if pdfium:
        r = subprocess.run([pdfium, "-I", "-c", LEER_PDFIUM, AQUI, ruta], capture_output=True, text=True, timeout=300)
        return json.loads(r.stdout) if r.returncode == 0 else {"fallo": r.stderr[-300:]}
    if visor and otra:
        r = subprocess.run([visor, "--comparar-pdf", ruta, otra], capture_output=True, text=True, timeout=300)
        return {"codigo": r.returncode, "dice": (r.stdout.strip().splitlines() or [""])[-1]}
    return None


def comparar(nombre, original, a, b, ra, rb, pdfium, visor, antes=None):
    """Lo que tiene que salir igual entre a (Python) y b (C) tras un encargo. `antes`: los bytes de los dos antes del encargo,
    para ver que uno que no se guarda (0.61: los trazos mal escritos) no los toca"""
    claves = ("ok", "codigo", "incremental", "puestas", "quitadas")
    comprobar({k: ra.get(k) for k in claves} == {k: rb.get(k) for k in claves},
              "%s: la misma respuesta: %s" % (nombre, {k: rb.get(k) for k in claves if k in rb}))
    if not (ra.get("ok") and rb.get("ok")):
        if antes and not ra.get("ok") and not rb.get("ok"):
            comprobar(open(a, "rb").read() == antes[0] and open(b, "rb").read() == antes[1] and ra.get("error") == rb.get("error"),
                      "%s: el mismo mensaje y los dos PDF, sin tocar" % nombre)
        return
    datos = open(original, "rb").read()
    da, db = open(a, "rb").read(), open(b, "rb").read()
    if ra.get("incremental"):
        # cada uno con lo que tenía él antes (0.61): los dos no son iguales byte a byte, porque MuPDF hace el /ID nuevo de cada
        # guardado con la hora, y basta con que los dos caminos guarden en segundos distintos
        pa, pb = antes if antes else (datos, datos)
        comprobar(da[:len(pa)] == pa and db[:len(pb)] == pb and len(da) >= len(pa) and len(db) >= len(pb),
                  "%s: el original, intacto al principio de los dos (se añade al final)" % nombre)
    oa, fa, pa = objetos(a)
    ob, fb, pb = objetos(b)
    distintos = sorted(x for x in set(oa) | set(ob) if oa.get(x) != ob.get(x))
    comprobar(pa == pb and not distintos and fa == fb,
              "%s: los mismos %d objetos, flujos y final del fichero (salvo fechas e /ID)%s" %
              (nombre, len(oa), "" if not distintos else ": distintos %s" % distintos[:8]))
    for x in distintos[:3]:
        print("      %d (Python): %s" % (x, (oa.get(x) or [b"-"])[0][:400]))
        print("      %d (C):      %s" % (x, (ob.get(x) or [b"-"])[0][:400]))
    if fa != fb:
        print("      final (Python): %s\n      final (C):      %s" % (fa[:300], fb[:300]))
    if pdfium:
        xa, xb = dibujo_y_marcas(a, pdfium, None), dibujo_y_marcas(b, pdfium, None)
        comprobar("fallo" not in xa and xa.get("dibujos") == xb.get("dibujos"),
                  "%s: PDFium dibuja igual las %d páginas" % (nombre, len(xa.get("dibujos") or [])))
        comprobar("fallo" not in xa and xa.get("marcas") == xb.get("marcas"),
                  "%s: la Mesa lee las mismas %d marcas (casos_marcas, con PDFium)" % (nombre, len(xa.get("marcas") or [])))
    elif visor:
        x = dibujo_y_marcas(a, None, visor, b)
        comprobar(x and x.get("codigo") == 0, "%s: PDFium dibuja igual y la Mesa lee lo mismo (%s)" % (nombre, x and x.get("dice")))


def con_c(c, encargo, carpeta, nombre, cuenta):
    """La herramienta en C y, si contesta «usar-python», Python (como la app). Apunta si el encargo llevaba trazos a mano y
    pasó a Python: en el iPad sería un fallo (0.61)"""
    r = lanzar([c], encargo, carpeta, nombre)
    if r.get("codigo") == "usar-python":
        cuenta["python"] += 1
        if any(isinstance(m, dict) and m.get("tipo") == "trazo" for m in encargo.get("poner") or []):
            cuenta["trazos-a-python"].append(r.get("error"))
        return lanzar([sys.executable, "-I", GUARDAR], encargo, carpeta, nombre)
    cuenta["c"] += 1
    return r


def serie(titulo, base, carpeta, c, pdfium, visor, cuenta, encargos):
    print(titulo)
    a = os.path.join(carpeta, "python.pdf")
    b = os.path.join(carpeta, "c.pdf")
    shutil.copyfile(base, a)
    shutil.copyfile(base, b)
    for nombre, hacer in encargos:
        original = os.path.join(carpeta, "antes.pdf")
        shutil.copyfile(a, original)
        ea, eb = hacer(a), hacer(b)
        ea = dict(ea, pdf=a)
        eb = dict(eb, pdf=b)
        antes = (open(a, "rb").read(), open(b, "rb").read())
        ra = lanzar([sys.executable, "-I", GUARDAR], ea, carpeta, "encargo-python.json")
        rb = con_c(c, eb, carpeta, "encargo-c.json", cuenta)
        comparar(nombre, original, a, b, ra, rb, pdfium, visor, antes)


def corpus(carpeta_corpus, carpeta, c, pdfium, visor, cuenta):
    """Unas marcas de cada clase en la primera página de cada PDF del corpus del usuario: solo se cuenta (sin nombres)"""
    pdfs = sorted(glob.glob(os.path.join(carpeta_corpus, "**", "*.pdf"), recursive=True))
    print("Corpus: %d PDF" % len(pdfs))
    antes = len(resultados)
    for k, ruta in enumerate(pdfs):
        try:
            d = pymupdf.open(ruta)
            if d.needs_pass or d.page_count < 1:
                d.close()
                continue
            r = d[0].mediabox
            d.close()
        except Exception:  # noqa: BLE001
            continue
        x, y = r.x0 + 40, r.y0 + 60
        enc = {"poner": [
            {"id": "c-r", "tipo": "resaltado", "comentario": "prueba", "lineas": [linea(1, x, y + 40, 100, 10)]},
            {"id": "c-s", "tipo": "subrayado", "lineas": [linea(1, x, y + 20, 100, 10)]},
            {"id": "c-n", "tipo": "nota", "lineas": [linea(1, x + 150, y, 20, 20)]},
            {"id": "c-t", "tipo": "texto", "texto": "Un cuadro de prueba con tildes", "lineas": [linea(1, x + 200, y + 40, 80, 14)]},
            trazo("c-a", 1, [[[x + 300, y], [x + 330, y + 25], [x + 360, y + 5]], [[x + 300, y + 40]]], color="#1971C2",
                  grosor=2, opacidad=0.6),   # 0.61: lo escrito a mano
        ], "quitar": []}
        sub = os.path.join(carpeta, "corpus-%d" % k)
        os.makedirs(sub, exist_ok=True)
        try:
            serie("  PDF %d" % (k + 1), ruta, sub, c, pdfium, visor, cuenta, [("PDF %d" % (k + 1), lambda r_: enc)])
        finally:
            shutil.rmtree(sub, ignore_errors=True)
    hechos = resultados[antes:]
    print("Corpus: %d de %d comprobaciones iguales" % (sum(hechos), len(hechos)))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--c", required=True, help="la herramienta tcee-guardar")
    p.add_argument("--pdfium", help="un Python con pypdfium2 (el de scripts/visor/pdfium_nube.sh)")
    p.add_argument("--visor", help="el programa de las pruebas del visor (pruebas-visor), con PDFium")
    p.add_argument("--sin-dibujo", action="store_true", help="solo los objetos, sin PDFium (scripts/instalar_mupdf_ios.sh)")
    p.add_argument("--carpeta")
    p.add_argument("--corpus")
    a = p.parse_args()
    carpeta = a.carpeta or tempfile.mkdtemp(prefix="dos-caminos-")
    os.makedirs(carpeta, exist_ok=True)
    cuenta = {"c": 0, "python": 0, "trazos-a-python": []}
    base = os.path.join(carpeta, "prueba.pdf")
    crear(base)
    serie("PDF de prueba (cinco páginas)", base, carpeta, a.c, a.pdfium, a.visor, cuenta, vueltas(base))
    roto = os.path.join(carpeta, "roto.pdf")
    danado(base, roto)
    enc = {"poner": [{"id": "r-1", "tipo": "resaltado", "lineas": [linea(1, 100, 700)]},
                     {"id": "r-n", "tipo": "nota", "lineas": [linea(1, 300, 600, 20, 20)]}], "quitar": []}
    serie("PDF dañado (se guarda entero)", roto, carpeta, a.c, a.pdfium, a.visor, cuenta, [("dañado", lambda r: enc)])
    enc_t = {"poner": [trazo("r-t", 2, [[[100, 600], [200, 650], [250, 610]], [[300, 600]]], color="#D6336C", grosor=3,
                             opacidad=0.4),
                       {"id": "r-1", "tipo": "resaltado", "lineas": [linea(1, 100, 680)]}], "quitar": []}
    serie("PDF dañado con trazos a mano (0.61; se guarda entero)", roto, carpeta, a.c, a.pdfium, a.visor, cuenta,
          [("dañado, con trazos", lambda r: enc_t)])
    comprobar(not cuenta["trazos-a-python"], "lo escrito a mano nunca pasa a Python (el iPad no lo tiene)%s" %
              ("" if not cuenta["trazos-a-python"] else ": %s" % cuenta["trazos-a-python"][:3]))
    if a.corpus and os.path.isdir(a.corpus):
        corpus(a.corpus, carpeta, a.c, a.pdfium, a.visor, cuenta)
    if a.pdfium or a.visor:
        dibujo = "con PDFium"
    elif a.sin_dibujo:
        dibujo = "solo los objetos, sin PDFium, como se pidió"
    else:
        dibujo = "sin PDFium: no se compara el dibujo"
    print("Guardar por los dos caminos: %d de %d iguales (la herramienta en C hizo %d encargos y pasó %d a Python; %s)" %
          (sum(resultados), len(resultados), cuenta["c"], cuenta["python"], dibujo))
    sys.exit(0 if all(resultados) and (a.pdfium or a.visor or a.sin_dibujo) else 1)


if __name__ == "__main__":
    main()
