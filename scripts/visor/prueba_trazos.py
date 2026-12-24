#!/usr/bin/env python3
"""0.61: lo escrito a mano (tipo «trazo», una anotación Ink) al guardar las marcas de la Mesa (main/VISOR.md §10b).

guardar_dos_caminos.py dice que Python y la C dan el mismo PDF; esta prueba dice que ese PDF está bien. Guarda trazos en un PDF
de prueba con scripts/mesa_guardar.py o, con --c, con la herramienta en C (tcee-guardar, app/mac/MuPDF; como la app, pero un
encargo con trazos que la herramienta pasara a Python cuenta como fallo: el iPad no tiene Python), lo vuelve a abrir con
PyMuPDF y comprueba:
  · la clase Ink, el /NM, el comentario, el color (/C), el grosor (/BS /W), la opacidad (/CA, y «/H gs» en la apariencia) y
    los de siempre si faltan (la tinta, 2,5 puntos y sin transparencia);
  · que cada punto de la /InkList cae donde se pidió (a 0,01 puntos) en páginas normales, giradas 90°, 180° y 270°, con la
    MediaBox desplazada y con la CropBox más pequeña, y que el /Rect encierra los puntos;
  · que se guarda al final del fichero (lo de antes, intacto);
  · rehacer (una sola marca con ese /NM, en su sitio nuevo; una de otro programa rehecha a mano conserva su autor y su
    fecha) y borrar (por /NM y por el id de respaldo);
  · los trazos mal escritos: «trazo», un mensaje sin el comentario de la marca y el PDF sin tocar; 10 000 puntos justos sí,
    10 001 no;
  · con --pdfium (un Python con pypdfium2, el de scripts/visor/pdfium_nube.sh), que PDFium pinta en cada punto pedido, del
    color que toca con su opacidad, y que lo borrado o rehecho ya no se pinta en su sitio de antes.
Aparte, la página girada con la MediaBox desplazada: el trazo cae donde cae un resaltado del mismo sitio, corridos los dos por
el origen de la caja (lo hace así PyMuPDF con todas las marcas; hallazgo de la 0.61, §10b). Se comprueba que van juntos.

Uso (con el Python que tenga PyMuPDF, el de ~/.tcee/mesa o el de scripts/visor/mupdf_nube.sh):
  python scripts/visor/prueba_trazos.py [--c tcee-guardar] [--pdfium PYTHON] [--carpeta DIR]
Última línea: «Trazos a mano: A de T bien (…)»; código de salida 0 si todo sale bien.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import tempfile

import pymupdf

AQUI = os.path.dirname(os.path.abspath(__file__))
GUARDAR = os.path.join(os.path.dirname(AQUI), "mesa_guardar.py")
FECHA_VIEJA = "D:20200102030405Z"
TINTA = (0.11, 0.11, 0.12)            # la de un trazo sin color (mesa_guardar.TINTA, #1C1C1F)
SECRETO = "SECRETO-del-comentario"   # el comentario de las marcas mal escritas: no puede salir en el mensaje

# (giro, MediaBox, CropBox) de cada página; la 7, la del hallazgo
PAGINAS = [(0, None, None), (90, None, None), (180, None, None), (270, None, None),
           (0, (20, 30, 632, 822), None), (0, None, (30, 40, 560, 750)), (90, (20, 30, 632, 822), None)]

# PDFium: el color de cada punto pedido, con las marcas y sin ellas (en la nube, con pypdfium2)
PINTAR = r"""
import ctypes, json, sys
import pypdfium2 as pdfium
import pypdfium2.raw as c
pdf = pdfium.PdfDocument(sys.argv[1])
preguntas = json.loads(sys.argv[2])
hechas, res = {}, []
for pagina, x, y in preguntas:
    if pagina not in hechas:
        p = pdf[pagina - 1]
        hechas[pagina] = (p, p.render(scale=2, draw_annots=True).to_pil().convert("RGB"),
                          p.render(scale=2, draw_annots=False).to_pil().convert("RGB"))
    p, con, sin = hechas[pagina]
    dx, dy = ctypes.c_int(), ctypes.c_int()
    c.FPDF_PageToDevice(p.raw, 0, 0, con.width, con.height, 0, x, y, ctypes.byref(dx), ctypes.byref(dy))
    cerca, cambiados = [], 0
    for i in range(-2, 3):
        for j in range(-2, 3):
            u, v = dx.value + i, dy.value + j
            if 0 <= u < con.width and 0 <= v < con.height:
                cambiados += con.getpixel((u, v)) != sin.getpixel((u, v))
                if abs(i) <= 1 and abs(j) <= 1:
                    cerca.append(con.getpixel((u, v)))
    res.append({"cambiados": cambiados, "cerca": cerca})
print(json.dumps(res))
"""

resultados = []


def comprobar(cond, texto):
    resultados.append(bool(cond))
    print(("  ✓ " if cond else "  ✗ ") + texto)
    return bool(cond)


def crear(ruta):
    """Las siete páginas, vacías salvo un renglón arriba; en la 1, un trazo «de otro programa» con /NM, autor y fecha vieja; en
    la 3, otro sin /NM"""
    doc = pymupdf.open()
    for giro, media, recorte in PAGINAS:
        p = doc.new_page(width=612, height=792)
        if media:
            doc.xref_set_key(p.xref, "MediaBox", "[%g %g %g %g]" % media)
        if recorte:
            doc.xref_set_key(p.xref, "CropBox", "[%g %g %g %g]" % recorte)
        if giro:
            p.set_rotation(giro)
    for k in range(len(PAGINAS)):
        p = doc[k]
        p.insert_text(pymupdf.Point(100, 720) * p.transformation_matrix, "Página %d de la prueba de los trazos" % (k + 1),
                      fontsize=11)
    p = doc[0]
    m = p.transformation_matrix
    a = p.add_ink_annot([[tuple(pymupdf.Point(x, y) * m) for x, y in ((400, 600), (450, 650))]])
    a.set_info(title="Marcelo Pérez", content="a mano en otro programa")
    a.update()
    doc.xref_set_key(a.xref, "NM", pymupdf.get_pdf_str("ajeno-1"))
    doc.xref_set_key(a.xref, "CreationDate", pymupdf.get_pdf_str(FECHA_VIEJA))
    p = doc[2]
    m = p.transformation_matrix
    b = p.add_ink_annot([[tuple(pymupdf.Point(x, y) * m) for x, y in ((400, 600), (450, 650))]])
    b.update()
    doc.xref_set_key(b.xref, "NM", "null")
    doc.save(ruta)
    doc.close()


def linea(pagina, puntos):
    xs = [p[0] for t in puntos for p in t]
    ys = [p[1] for t in puntos for p in t]
    return {"pagina": pagina, "x": min(xs), "y": min(ys), "ancho": max(xs) - min(xs), "alto": max(ys) - min(ys)}


def trazo(ident, pagina, puntos, **datos):
    marca = {"id": ident, "tipo": "trazo", "trazos": puntos, "comentario": "", "texto": "", "tamano": 0,
             "lineas": [linea(pagina, puntos)]}
    marca.update(datos)
    return marca


def color(hexa):
    v = int(hexa.lstrip("#"), 16)
    return ((v >> 16 & 255) / 255, (v >> 8 & 255) / 255, (v & 255) / 255)


class Guardar:
    """mesa_guardar.py o, con --c, la herramienta (y Python si contesta «usar-python», como la app en el Mac)"""

    def __init__(self, herramienta, carpeta):
        self.herramienta, self.carpeta = herramienta, carpeta
        self.a_python = []

    def __call__(self, encargo):
        fichero = os.path.join(self.carpeta, "encargo.json")
        with open(fichero, "w", encoding="utf-8") as f:
            json.dump(encargo, f, ensure_ascii=False)

        def correr(programa):
            r = subprocess.run(programa + [fichero], capture_output=True, text=True, timeout=300)
            lineas = [x for x in r.stdout.splitlines() if x.strip()]
            return json.loads(lineas[-1]) if lineas else {"ok": False, "codigo": "nada", "error": r.stderr[-300:]}

        if self.herramienta:
            r = correr([self.herramienta])
            if r.get("codigo") != "usar-python":
                return r
            self.a_python.append(r.get("error"))
        return correr([sys.executable, "-I", GUARDAR])


def por_nm(ruta):
    """id → [(página, xref)] de todas las anotaciones (menos ventanitas)"""
    doc = pymupdf.open(ruta)
    res = {}
    for k in range(doc.page_count):
        for a in doc[k].annots():
            res.setdefault(a.info.get("id") or "", []).append((k + 1, a.xref))
    doc.close()
    return res


def numeros(texto):
    return [float(x) for x in re.findall(r"-?\d*\.?\d+(?:[eE][-+]?\d+)?", texto)]


def leer(ruta, xref):
    """Lo que interesa de una anotación, leído del PDF tal cual (sin pasar por las coordenadas de PyMuPDF)"""
    doc = pymupdf.open(ruta)
    datos = {}
    for k in range(doc.page_count):
        for a in doc[k].annots():
            if a.xref != xref:
                continue
            datos["clase"] = a.type[1]
            datos["color"] = a.colors.get("stroke")
            datos["grosor"] = a.border.get("width")
            datos["opacidad"] = a.opacity
            datos["comentario"] = a.info.get("content")
            datos["autor"] = a.info.get("title")
            datos["fecha"] = a.info.get("creationDate")
            t, v = doc.xref_get_key(xref, "InkList")
            datos["tinta"] = [list(zip(numeros(s)[0::2], numeros(s)[1::2])) for s in re.findall(r"\[([^\[\]]*)\]", v)] \
                if t == "array" else []
            datos["rect"] = numeros(doc.xref_get_key(xref, "Rect")[1])
            t, ap = doc.xref_get_key(xref, "AP/N")
            datos["apariencia"] = doc.xref_stream(int(ap.split()[0])).decode("latin-1") if t == "xref" else ""
    doc.close()
    return datos


def pintado(pdfium, ruta, preguntas):
    if not pdfium:
        return None
    r = subprocess.run([pdfium, "-I", "-c", PINTAR, ruta, json.dumps(preguntas)], capture_output=True, text=True, timeout=300)
    if r.returncode != 0:
        print("  · PDFium no ha podido dibujar: %s" % r.stderr[-300:])
        return None
    return json.loads(r.stdout)


def esperado(c, opacidad):
    """El color de un punto bien pintado sobre el papel blanco, de 0 a 255"""
    return tuple(255 * (opacidad * x + (1 - opacidad)) for x in c)


def cerca_de(pixeles, objetivo, margen=14):
    return min(max(abs(p[i] - objetivo[i]) for i in range(3)) for p in pixeles) <= margen if pixeles else False


def revisar(ruta, ident, pagina, puntos, c, grosor, opacidad, comentario, pdfium, nombre):
    """Las comprobaciones de una marca a mano ya guardada"""
    hay = por_nm(ruta).get(ident, [])
    if not comprobar(len(hay) == 1 and hay[0][0] == pagina, "%s: una sola anotación con su /NM, en la página %d: %s" %
                     (nombre, pagina, hay)):
        return
    d = leer(ruta, hay[0][1])
    comprobar(d["clase"] == "Ink", "%s: de la clase Ink (%s)" % (nombre, d["clase"]))
    comprobar(d["color"] and all(abs(d["color"][i] - c[i]) < 0.002 for i in range(3)),
              "%s: del color pedido: %s" % (nombre, d["color"]))
    comprobar(abs((d["grosor"] or 0) - grosor) < 1e-4, "%s: con el grosor pedido (/BS /W %s)" % (nombre, d["grosor"]))
    if opacidad < 1:
        comprobar(abs(d["opacidad"] - opacidad) < 1e-6 and "/H gs" in d["apariencia"],
                  "%s: con la opacidad pedida (/CA %s y /H gs en la apariencia)" % (nombre, d["opacidad"]))
    else:
        comprobar(d["opacidad"] == -1 and "/H gs" not in d["apariencia"], "%s: sin transparencia (/CA %s)" % (nombre, d["opacidad"]))
    comprobar((d["comentario"] or "") == comentario, "%s: con su comentario" % nombre)
    pedidos = [[tuple(map(float, p)) for p in t] for t in puntos]
    lejos = max((abs(a[0] - b[0]) + abs(a[1] - b[1]) for t, s in zip(pedidos, d["tinta"]) for a, b in zip(t, s)), default=9e9)
    comprobar([len(t) for t in d["tinta"]] == [len(t) for t in pedidos] and lejos < 0.01,
              "%s: cada punto, donde se pidió, en el espacio del PDF (a %.4f como mucho)" % (nombre, lejos))
    x0, y0, x1, y1 = d["rect"][:4]
    dentro = all(min(x0, x1) <= p[0] <= max(x0, x1) and min(y0, y1) <= p[1] <= max(y0, y1) for t in pedidos for p in t)
    comprobar(dentro and " w" in d["apariencia"] and " RG" in d["apariencia"],
              "%s: con su apariencia y un /Rect que encierra los puntos" % nombre)
    if pdfium:
        preguntas = [(pagina, p[0], p[1]) for t in pedidos for p in t]
        r = pintado(pdfium, ruta, preguntas)
        objetivo = esperado(c, opacidad)
        bien = r is not None and all(x["cambiados"] > 0 and cerca_de(x["cerca"], objetivo) for x in r)
        comprobar(bien, "%s: PDFium lo pinta en los %d puntos, del color que toca con su opacidad %s" %
                  (nombre, len(preguntas), "" if bien or r is None else
                   [(x["cambiados"], x["cerca"][4] if len(x["cerca"]) > 4 else None) for x in r][:4]))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--c", help="la herramienta tcee-guardar (si no, mesa_guardar.py)")
    p.add_argument("--pdfium", help="un Python con pypdfium2 (el de scripts/visor/pdfium_nube.sh)")
    p.add_argument("--carpeta")
    a = p.parse_args()
    carpeta = a.carpeta or tempfile.mkdtemp(prefix="prueba-trazos-")
    os.makedirs(carpeta, exist_ok=True)
    pdfium = a.pdfium if a.pdfium and os.path.exists(a.pdfium) else None
    guardar = Guardar(a.c, carpeta)
    ruta = os.path.join(carpeta, "Trazos -- PRUEBA (2026).pdf")
    crear(ruta)

    print("— poner: en las seis páginas, con datos de todas clases")
    ele = [[[100, 200], [100, 300], [200, 300]], [[250, 250]]]          # una ele y un punto suelto
    marcas = [  # (id, página, trazos, color, grosor, opacidad, comentario); None: que falte
        ("tcee-t1", 1, ele, "#1C1C1F", 2.5, 1.0, "La primera, con tildes: canción «» (paréntesis)"),
        ("tcee-t2", 2, ele, "#F2C94C", 12, 0.4, ""),                     # girada 90°: el rotulador
        ("tcee-t3", 3, ele, "#E03131", 3, 0.75, ""),                     # girada 180°
        ("tcee-t4", 4, ele, "#1971C2", 4, None, ""),                     # girada 270°
        ("tcee-t5", 5, ele, None, None, None, ""),                       # la MediaBox desplazada; lo de siempre
        ("tcee-t6", 6, [[[150.25, 220.5], [151.125, 260.75], [190.875, 261.5]], [[300, 400], [301, 401]]],
         "#6FCF97", 6, 0.5, ""),                                         # la CropBox más pequeña; con decimales
    ]
    poner = []
    for ident, pagina, puntos, col, grosor, opacidad, comentario in marcas:
        datos = {"comentario": comentario}
        for clave, valor in (("color", col), ("grosor", grosor), ("opacidad", opacidad)):
            if valor is not None:
                datos[clave] = valor
        poner.append(trazo(ident, pagina, puntos, **datos))
    poner.append(trazo("tcee-t7", 7, [[[150, 300], [200, 300]]], color="#9B59B6", grosor=3))
    poner.append({"id": "tcee-r7", "tipo": "resaltado", "lineas": [{"pagina": 7, "x": 150, "y": 300, "ancho": 50, "alto": 10}]})
    poner.append(dict(trazo("tcee-fuera", 1, [[[10, 10]]]), lineas=[{"pagina": 9, "x": 10, "y": 10, "ancho": 0, "alto": 0}]))
    antes = open(ruta, "rb").read()
    r = guardar({"pdf": ruta, "poner": poner, "quitar": []})
    comprobar(r.get("ok") and r.get("incremental") is True and r.get("puestas") == 8 and r.get("quitadas") == 0,
              "pone 8 marcas (la de fuera del PDF no cuenta), al final del fichero: %s" % r)
    despues = open(ruta, "rb").read()
    comprobar(despues[:len(antes)] == antes and len(despues) > len(antes), "lo que había en el PDF queda intacto, al principio")
    for ident, pagina, puntos, col, grosor, opacidad, comentario in marcas:
        revisar(ruta, ident, pagina, puntos, color(col) if col else TINTA, 2.5 if grosor is None else grosor,
                1.0 if opacidad is None else opacidad, comentario, pdfium,
                "%s (página %d, %s)" % (ident, pagina, ("girada %d°" % PAGINAS[pagina - 1][0]) if PAGINAS[pagina - 1][0]
                                        else "MediaBox desplazada" if PAGINAS[pagina - 1][1]
                                        else "CropBox más pequeña" if PAGINAS[pagina - 1][2] else "normal"))

    print("— la página girada con la MediaBox desplazada (el hallazgo): el trazo, con los resaltados")
    hay = por_nm(ruta)
    d = leer(ruta, hay["tcee-t7"][0][1])
    doc = pymupdf.open(ruta)
    q = numeros(doc.xref_get_key(hay["tcee-r7"][0][1], "QuadPoints")[1])
    doc.close()
    corrido_t = (d["tinta"][0][0][0] - 150, d["tinta"][0][0][1] - 300) if d.get("tinta") else None
    corrido_r = (min(q[0::2]) - 150, min(q[1::2]) - 300) if q else None
    comprobar(corrido_t and corrido_r and abs(corrido_t[0] - corrido_r[0]) < 0.01 and abs(corrido_t[1] - corrido_r[1]) < 0.01,
              "el trazo y el resaltado del mismo sitio van juntos: corridos los dos (%s y %s) por el origen de la caja" %
              (corrido_t, corrido_r))

    print("— rehacer y borrar")
    respaldo = None
    doc = pymupdf.open(ruta)
    for x in doc[2].annots():
        if x.type[1] == "Ink" and not x.info.get("id"):
            v = numeros(doc.xref_get_key(x.xref, "Rect")[1])
            respaldo = "p3-Ink-" + ",".join("%.1f" % (w + 0.0) for w in (min(v[0], v[2]), min(v[1], v[3]), max(v[0], v[2]),
                                                                           max(v[1], v[3])))
    doc.close()
    nuevos = [[[300, 500], [350, 520], [360, 480]]]
    ajeno = [[[400, 100], [450, 120]]]
    r = guardar({"pdf": ruta, "quitar": ["tcee-t2", respaldo or "p3-Ink-0,0,0,0", "no-existe"], "poner": [
        trazo("tcee-t1", 1, nuevos, color="#E03131", grosor=5, opacidad=0.6, comentario="rehecho"),
        trazo("ajeno-1", 1, ajeno, color="#1971C2", grosor=2),
    ]})
    comprobar(r.get("ok") and r.get("puestas") == 2 and r.get("quitadas") == 2, "rehace 2 y borra 2: %s" % r)
    revisar(ruta, "tcee-t1", 1, nuevos, color("#E03131"), 5, 0.6, "rehecho", pdfium, "tcee-t1 rehecha")
    revisar(ruta, "ajeno-1", 1, ajeno, color("#1971C2"), 2, 1.0, "", pdfium, "la de otro programa, rehecha a mano")
    hay = por_nm(ruta)
    d = leer(ruta, hay["ajeno-1"][0][1]) if hay.get("ajeno-1") else {}
    comprobar(d.get("autor") == "Marcelo Pérez" and (d.get("fecha") or "").startswith(FECHA_VIEJA),
              "la de otro programa conserva su autor y su fecha: %s, %s" % (d.get("autor"), d.get("fecha")))
    doc = pymupdf.open(ruta)
    sin_nm = [x for x in doc[2].annots() if x.type[1] == "Ink" and not x.info.get("id")]
    doc.close()
    comprobar("tcee-t2" not in hay and not sin_nm, "borradas: la del rotulador (por /NM) y la sin /NM (por su id de respaldo)")
    if pdfium:
        viejos = pintado(pdfium, ruta, [(1, x, y) for t in ele for x, y in t] + [(2, x, y) for t in ele for x, y in t])
        comprobar(viejos is not None and all(x["cambiados"] == 0 for x in viejos),
                  "PDFium ya no pinta nada donde estaban la rehecha y la borrada")

    print("— trazos mal escritos: no se guarda nada")
    bien = trazo("tcee-bien", 1, [[[500, 500], [520, 520]]])
    malos = [("sin trazos", {"trazos": []}), ("sin la clave", None), ("un trazo vacío", {"trazos": [[[1, 1]], []]}),
             ("10 001 puntos", {"trazos": [[[1, 1]] * 6000, [[2, 2]] * 4001]}),
             ("un punto de uno", {"trazos": [[[1]]]}), ("un punto de tres", {"trazos": [[[1, 2, 3]]]}),
             ("un punto con un texto", {"trazos": [[["1", 2]]]}), ("un punto con un booleano", {"trazos": [[[True, 2]]]}),
             ("un punto sin número", {"trazos": [[[float("nan"), 2]]]}), ("un punto lejísimos", {"trazos": [[[1e6, 2]]]}),
             ("«trazos» que no es una lista", {"trazos": "x"}), ("un trazo que no es una lista", {"trazos": [{"x": 1}]}),
             ("grosor 0", {"grosor": 0}), ("grosor negativo", {"grosor": -1}), ("grosor 201", {"grosor": 201}),
             ("grosor en texto", {"grosor": "2"}), ("opacidad 0", {"opacidad": 0}), ("opacidad 1,01", {"opacidad": 1.01}),
             ("opacidad en texto", {"opacidad": "1"})]
    for nombre, datos in malos:
        mala = trazo("tcee-mala", 1, [[[10, 10], [20, 20]]], comentario=SECRETO)
        if datos is None:
            del mala["trazos"]
        else:
            mala.update(datos)
        antes = open(ruta, "rb").read()
        r = guardar({"pdf": ruta, "poner": [bien, mala], "quitar": ["tcee-t1"]})
        comprobar(not r.get("ok") and r.get("codigo") == "trazo" and "marca 2" in (r.get("error") or "")
                  and SECRETO not in (r.get("error") or "") and open(ruta, "rb").read() == antes,
                  "%s: «trazo», sin el comentario en el mensaje y el PDF sin tocar: %s" % (nombre, r.get("error")))
    limites = [("10 000 puntos justos", {"trazos": [[[50 + k * 0.05, 100 + k % 50] for k in range(5000)]] * 2}),
               ("grosor 200", {"grosor": 200}), ("opacidad 0,01", {"opacidad": 0.01}), ("un punto con enteros", {"trazos": [[[7, 8]]]})]
    for k, (nombre, datos) in enumerate(limites):
        mala = trazo("tcee-limite-%d" % k, 1, [[[10, 10], [20, 20]]])
        mala.update(datos)
        r = guardar({"pdf": ruta, "poner": [mala], "quitar": []})
        comprobar(r.get("ok") and r.get("puestas") == 1, "%s: se guarda: %s" % (nombre, r))
    if a.c:
        comprobar(not guardar.a_python, "lo escrito a mano nunca pasa a Python (el iPad no lo tiene)%s" %
                  ("" if not guardar.a_python else ": %s" % guardar.a_python[:3]))

    print("\nPDF en %s" % carpeta)
    camino = "por la herramienta en C" if a.c else "por mesa_guardar.py"
    print("Trazos a mano: %d de %d bien (%s; %s)" % (sum(resultados), len(resultados), camino,
                                                     "con PDFium" if pdfium else "sin PDFium: no se mira el dibujo"))
    sys.exit(0 if all(resultados) else 1)


if __name__ == "__main__":
    main()
