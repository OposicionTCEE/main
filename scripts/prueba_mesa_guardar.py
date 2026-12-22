#!/usr/bin/env python3
"""Prueba de scripts/mesa_guardar.py (main/APP.md §21): guarda marcas en PDF de prueba y comprueba lo escrito.

Comprueba que se guarda al final del fichero (lo de antes, intacto), que el /Rect y los /QuadPoints quedan en el espacio del
PDF que usa la Mesa (también con la página girada y con la MediaBox desplazada), el /NM, el comentario, los tipos de la 0.10
(resaltado, subrayado, tachado de color, mensaje para un agente, texto sin fondo con su tamaño de letra, que crece si no cabe,
y nota nueva), borrar y cambiar anotaciones de otro programa (con y sin /NM) y el guardado entero cuando el PDF está dañado.
Uso: python prueba_mesa_guardar.py [carpeta de salida] [--c tcee-guardar]   (necesita PyMuPDF: el Python de ~/.tcee/mesa lo tiene)
Desde la 0.57, con --c, por el camino en C (app/mac/MuPDF, main/VISOR.md §10b): la herramienta y, si contesta «usar-python»,
mesa_guardar.py, como la app. Lo hace también scripts/instalar_app.sh antes de aprobar ese camino.
"""
import json
import os
import subprocess
import sys
import tempfile

import pymupdf

AQUI = os.path.dirname(os.path.abspath(__file__))
GUARDAR = os.path.join(AQUI, "mesa_guardar.py")
fallos = []


def comprobar(cond, texto):
    print(("  ✓ " if cond else "  ✗ ") + texto)
    if not cond:
        fallos.append(texto)


def crear(ruta):
    """Tres páginas con una línea de texto en (100, 700) del espacio del PDF: normal, girada 90° y con la MediaBox desplazada.
    En la primera, dos anotaciones «de Acrobat»: una con /NM y otra sin él."""
    doc = pymupdf.open()
    for k in range(3):
        p = doc.new_page(width=612, height=792)
        p.insert_text((100, 792 - 700), "Hola mundo de prueba, línea %d" % (k + 1), fontsize=12)
        p.insert_text((100, 792 - 680), "Segunda línea del texto de la página", fontsize=12)
    doc[1].set_rotation(90)
    doc.xref_set_key(doc[2].xref, "MediaBox", "[20 30 632 822]")
    p = doc[0]
    a = p.add_highlight_annot(pymupdf.Rect(100, 300, 200, 314))
    a.set_info(content="de Acrobat", title="Marcelo")
    a.update()
    doc.xref_set_key(a.xref, "NM", pymupdf.get_pdf_str("acrobat-123"))
    b = p.add_highlight_annot(pymupdf.Rect(100, 400, 200, 414))
    b.update()
    doc.xref_set_key(b.xref, "NM", "null")
    doc.save(ruta)
    doc.close()


def rect(doc, xref):
    t, v = doc.xref_get_key(xref, "Rect")
    x0, y0, x1, y1 = [float(x) for x in v.strip("[] ").split()]
    return (min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1))


def quads(doc, xref):
    t, v = doc.xref_get_key(xref, "QuadPoints")
    return [float(x) for x in v.strip("[] ").split()] if t == "array" else []


PAGINAS = []   # las páginas de las anotaciones que se miran: una anotación de PyMuPDF solo vale mientras viva su página


def por_nm(doc):
    hallados = {}
    for pno in range(doc.page_count):
        pagina = doc[pno]
        PAGINAS.append(pagina)
        for a in pagina.annots():
            hallados[(a.info.get("id") or "")] = (pno, a.xref, pagina.load_annot(a.xref))
    return hallados


HERRAMIENTA = None   # --c: la herramienta en C (0.57)


def lanzar(encargo, carpeta):
    fichero = os.path.join(carpeta, "encargo.json")
    with open(fichero, "w", encoding="utf-8") as f:
        json.dump(encargo, f, ensure_ascii=False)

    def correr(programa):
        r = subprocess.run(programa + [fichero], capture_output=True, text=True, timeout=120)
        lineas = [x for x in r.stdout.splitlines() if x.strip()]
        return json.loads(lineas[-1]) if lineas else {"ok": False, "error": r.stderr}

    if HERRAMIENTA:
        r = correr([HERRAMIENTA])
        if r.get("codigo") != "usar-python":
            return r
    return correr([sys.executable, GUARDAR])


def main():
    global HERRAMIENTA
    args = sys.argv[1:]
    if "--c" in args:
        k = args.index("--c")
        HERRAMIENTA = args[k + 1]
        del args[k:k + 2]
    carpeta = args[0] if args else tempfile.mkdtemp(prefix="prueba-mesa-")
    os.makedirs(carpeta, exist_ok=True)
    ruta = os.path.join(carpeta, "Prueba -- AUTOR (2024).pdf")
    crear(ruta)
    with open(ruta, "rb") as f:
        antes = f.read()
    doc = pymupdf.open(ruta)
    sin_nm = [a for a in doc[0].annots() if not a.info.get("id")][0]
    r0 = rect(doc, sin_nm.xref)
    respaldo = "p1-Highlight-" + ",".join("%.1f" % v for v in r0)
    doc.close()

    linea1 = {"pagina": 1, "x": 98, "y": 696, "ancho": 180, "alto": 15}
    linea2 = {"pagina": 1, "x": 98, "y": 676, "ancho": 210, "alto": 15}
    largo = "Un texto bastante largo que no cabe en una sola línea de este cuadro tan estrecho, y sigue"
    encargo = {"pdf": ruta, "quitar": [respaldo], "poner": [
        {"id": "tcee-a", "tipo": "resaltado", "color": "#6FCF97", "lineas": [linea1, linea2], "comentario": "Mi comentario"},
        {"id": "tcee-b", "tipo": "tachado", "color": "#1971C2", "lineas": [dict(linea1, pagina=2)], "comentario": ""},
        {"id": "tcee-c", "tipo": "texto", "texto": "Ojo: fecha y año", "tamano": 14, "color": "#1C1C1F",
         "lineas": [{"pagina": 3, "x": 120, "y": 600, "ancho": 110, "alto": 22}]},
        {"id": "tcee-d", "tipo": "mensaje", "color": "#D6336C", "lineas": [dict(linea1, pagina=3, x=118, y=726)],
         "comentario": "Mensaje para un agente [3.B.15]: comprobar el dato"},
        {"id": "acrobat-123", "tipo": "resaltado", "color": "#56CCF2", "comentario": "de Acrobat, cambiado",
         "lineas": [{"pagina": 1, "x": 100, "y": 792 - 314, "ancho": 100, "alto": 14}]},
        {"id": "tcee-e", "tipo": "subrayado", "color": "#D4A106", "lineas": [linea2], "comentario": "subrayado"},
        {"id": "tcee-f", "tipo": "encargo", "color": "#D6336C", "lineas": [dict(linea2, pagina=2)],
         "comentario": "Encargo para el 3.B.15: lo de la 0.9"},
        {"id": "tcee-g", "tipo": "texto", "texto": largo, "tamano": 12, "lineas": [{"pagina": 1, "x": 300, "y": 400, "ancho": 90, "alto": 16}]},
        {"id": "tcee-n", "tipo": "nota", "color": "#F2C94C", "comentario": "Mi nota",
         "lineas": [{"pagina": 1, "x": 300, "y": 500, "ancho": 20, "alto": 20}]},
    ]}
    print("— guardar al final del fichero")
    r = lanzar(encargo, carpeta)
    comprobar(r.get("ok") and r.get("incremental") is True, "guarda al final del fichero: %s" % r)
    comprobar(r.get("puestas") == 9 and r.get("quitadas") == 1, "pone 9 marcas y quita 1: %s" % r)
    with open(ruta, "rb") as f:
        despues = f.read()
    comprobar(despues[:len(antes)] == antes and len(despues) > len(antes), "lo que había en el PDF queda intacto, al principio")

    doc = pymupdf.open(ruta)
    m = por_nm(doc)
    comprobar(set(["tcee-a", "tcee-b", "tcee-c", "tcee-d", "tcee-e", "tcee-f", "tcee-g", "tcee-n", "acrobat-123"]) <= set(m),
              "cada marca lleva su /NM: %s" % sorted(m))
    comprobar(not any(k == "" for k in m), "la anotación sin /NM que se borró ya no está")
    pno, xref, a = m["tcee-a"]
    q = quads(doc, xref)
    comprobar(pno == 0 and len(q) == 16 and a.type[1] == "Highlight", "resaltado de dos líneas: un resaltado con 2 cuadriláteros")
    xs, ys = q[0::2], q[1::2]
    comprobar(abs(min(xs) - 98) < 0.6 and abs(max(xs) - 308) < 0.6 and abs(min(ys) - 676) < 0.6 and abs(max(ys) - 711) < 0.6,
              "sus /QuadPoints, en el espacio del PDF: %s" % q)
    comprobar(a.info.get("content") == "Mi comentario", "el comentario va en el resaltado")
    c = a.colors.get("stroke")
    comprobar(c and abs(c[0] - 0x6F / 255) < 0.01 and abs(c[1] - 0xCF / 255) < 0.01, "color verde: %s" % (c,))
    comprobar(abs((a.opacity if a.opacity is not None else 1) - 0.45) < 0.01, "opacidad del resaltado: %s" % a.opacity)

    pno, xref, a = m["tcee-b"]
    q = quads(doc, xref)
    xs, ys = q[0::2], q[1::2]
    comprobar(pno == 1 and a.type[1] == "StrikeOut", "tachado en la página girada")
    comprobar(abs(min(xs) - 98) < 0.6 and abs(min(ys) - 696) < 0.6 and abs(max(xs) - 278) < 0.6,
              "en la página girada, los /QuadPoints siguen en el espacio del PDF: %s" % q)
    r_b = rect(doc, xref)
    comprobar(abs(r_b[0] - 98) < 2 and abs(r_b[1] - 696) < 2, "y su /Rect también: %s" % (r_b,))
    c = a.colors.get("stroke")
    comprobar(c and abs(c[2] - 0xC2 / 255) < 0.01, "el tachado lleva el color que llega (azul): %s" % (c,))

    pno, xref, a = m["tcee-c"]
    rr = rect(doc, xref)
    comprobar(pno == 2 and a.type[1] == "FreeText" and a.info.get("content") == "Ojo: fecha y año", "cuadro de texto con su texto")
    comprobar(abs(rr[0] - 120) < 0.6 and abs(rr[2] - 230) < 0.6 and abs(rr[3] - 622) < 0.6,
              "con la MediaBox desplazada, el /Rect queda donde se pidió (arriba, a la izquierda y de ancho): %s" % (rr,))
    t, da = doc.xref_get_key(xref, "DA")
    comprobar("14" in da and "Tf" in da, "con su tamaño de letra: %s" % da)
    comprobar(not a.colors.get("fill") and doc.xref_get_key(xref, "IC")[0] == "null", "sin fondo: %s" % (a.colors,))

    pno, xref, a = m["tcee-g"]
    rg = rect(doc, xref)
    comprobar(pno == 0 and rg[3] - rg[1] > 40 and abs(rg[3] - 416) < 0.6,
              "un texto que no cabe: el cuadro crece hacia abajo, con su esquina de arriba en su sitio: %s" % (rg,))

    pno, xref, a = m["tcee-e"]
    comprobar(pno == 0 and a.type[1] == "Underline" and a.info.get("content") == "subrayado", "subrayado: una raya debajo (Underline)")
    comprobar(a.opacity is None or a.opacity < 0 or abs(a.opacity - 1) < 0.01, "la raya, sin transparencia: %s" % a.opacity)

    pno, xref, a = m["tcee-f"]
    c = a.colors.get("stroke")
    comprobar(a.type[1] == "Highlight" and c and abs(c[0] - 0xD6 / 255) < 0.01, "un encargo de la 0.9 se guarda como mensaje (magenta)")

    pno, xref, a = m["tcee-n"]
    rn = rect(doc, xref)
    comprobar(pno == 0 and a.type[1] == "Text" and a.info.get("content") == "Mi nota", "nota nueva, con su texto")
    comprobar(abs(rn[0] - 300) < 1.5 and abs(rn[3] - 520) < 1.5, "con su esquina de arriba a la izquierda en su sitio (el icono, a 1 punto): %s" % (rn,))

    pno, xref, a = m["tcee-d"]
    q = quads(doc, xref)
    comprobar(pno == 2 and abs(min(q[0::2]) - 118) < 0.6 and abs(min(q[1::2]) - 726) < 0.6,
              "mensaje con la MediaBox desplazada: %s" % q)
    comprobar(a.info.get("content") == "Mensaje para un agente [3.B.15]: comprobar el dato", "el mensaje lleva sus temas en el comentario")
    c = a.colors.get("stroke")
    comprobar(c and abs(c[0] - 0xD6 / 255) < 0.01 and abs(c[2] - 0x6C / 255) < 0.01, "en magenta: %s" % (c,))

    pno, xref, a = m["acrobat-123"]
    comprobar(a.info.get("content") == "de Acrobat, cambiado" and a.info.get("title") == "Marcelo",
              "la de Acrobat cambia de color y comentario y conserva su autor")
    doc.close()

    print("— cambiar el comentario de una nota de otro programa, moverla y borrar una propia")
    doc = pymupdf.open(ruta)
    n = doc[0].add_text_annot((500, 100), "nota de Vista Previa")
    n.update()
    doc.saveIncr()
    nm_nota = n.info.get("id")
    doc.close()
    # movida en la Mesa: su recuadro nuevo, en el espacio del PDF (la página 1 mide 792 de alto; MuPDF cuenta desde arriba)
    r = lanzar({"pdf": ruta, "quitar": ["tcee-b"], "poner": [{"id": nm_nota, "tipo": "nota", "comentario": "nota cambiada",
                                                              "lineas": [{"pagina": 1, "x": 200, "y": 300, "ancho": 20, "alto": 20}]}]}, carpeta)
    comprobar(r.get("ok") and r.get("puestas") == 1 and r.get("quitadas") == 1, "nota cambiada y tachado borrado: %s" % r)
    doc = pymupdf.open(ruta)
    m = por_nm(doc)
    comprobar("tcee-b" not in m and m[nm_nota][2].info.get("content") == "nota cambiada", "lo guardado se lee bien")
    rn = rect(doc, m[nm_nota][1])
    comprobar(abs(rn[0] - 200) < 1.5 and abs(rn[3] - 320) < 1.5, "la nota movida, en su sitio nuevo: %s" % (rn,))
    doc.close()

    print("— un PDF dañado: guardado entero")
    danado = os.path.join(carpeta, "dañado.pdf")
    crear(danado)
    with open(danado, "rb") as f:
        datos = f.read()
    corte = datos.rfind(b"startxref")
    with open(danado, "wb") as f:
        f.write(datos[:corte] + b"startxref\n999999\n%%EOF\n")   # tabla de referencias rota: hay que repararlo al abrir
    r = lanzar({"pdf": danado, "quitar": [], "poner": [{"id": "tcee-z", "tipo": "resaltado", "color": "#F2C94C", "lineas": [linea1]}]}, carpeta)
    comprobar(r.get("ok") and r.get("incremental") is False, "un PDF dañado se guarda entero: %s" % r)
    doc = pymupdf.open(danado)
    comprobar(doc.page_count == 3 and "tcee-z" in por_nm(doc), "y conserva sus páginas y la marca")
    doc.close()

    print("— errores")
    r = lanzar({"pdf": os.path.join(carpeta, "no-existe.pdf"), "poner": []}, carpeta)
    comprobar(not r.get("ok") and r.get("codigo") == "ruta", "un PDF que no existe: %s" % r.get("error"))
    r = lanzar({"pdf": ruta, "poner": [], "quitar": ["nada"]}, carpeta)
    comprobar(r.get("ok") and r.get("puestas") == 0 and r.get("quitadas") == 0, "sin cambios, no escribe")

    for k in range(3):
        doc = pymupdf.open(ruta)
        doc[k].get_pixmap(dpi=80).save(os.path.join(carpeta, "pagina-%d.png" % (k + 1)))
        doc.close()
    print("\nPDF y capturas en %s" % carpeta)
    if fallos:
        print("\nFallos:")
        for f in fallos:
            print("  ✗ " + f)
        sys.exit(1)
    print("\nTodo bien.")


if __name__ == "__main__":
    main()
