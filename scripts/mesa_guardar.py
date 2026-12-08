#!/usr/bin/env python3
"""Guarda las marcas de la Mesa en el mismo PDF, como Acrobat (main/APP.md §21).

Añade los cambios al final del fichero (guardado incremental): lo que ya había en el PDF no se reescribe ni se toca. Solo si
el PDF está dañado y no admite añadir al final, lo guarda entero (como haría Acrobat) en un fichero temporal, comprueba que
tiene las mismas páginas y entonces sustituye al de antes.

Lo lanza la app (TCEE.swift, orden «mesaGuardar») con el Python de ~/.tcee/mesa, que instala scripts/instalar_mesa.sh.
Uso: python mesa_guardar.py <encargo.json>

  {"pdf": ruta absoluta del PDF,
   "poner": [marca, …],     las nuevas y las cambiadas
   "quitar": [id, …]}       las borradas que ya estaban en el PDF

  marca: {"id", "tipo": subrayado | tachado | encargo | texto | nota | otra, "color": "#RRGGBB",
          "lineas": [{"pagina", "x", "y", "ancho", "alto"}], "comentario", "texto"}
    · coordenadas de PDFKit: puntos, con el origen abajo a la izquierda de la página sin girar (el espacio del propio PDF);
    · subrayado y encargo: resaltado; tachado: tachado; texto: un cuadro de texto («texto» es lo que dice; su primera línea
      da el sitio y el tamaño); el comentario va en el propio resaltado (/Contents), como en Acrobat;
    · nota y otra (anotaciones de otros programas): solo cambia su comentario.
  Una marca que ya estaba en el PDF se reconoce por su /NM o, si no lo tiene, por el id que le da la Mesa al leerla:
  «p<página>-<Tipo>-<x0>,<y0>,<x1>,<y1>» (su /Rect, con un decimal; se admite 1 punto de diferencia).

Contesta con una sola línea JSON por la salida estándar:
  {"ok": true, "incremental": true|false, "puestas": n, "quitadas": n}  o  {"ok": false, "codigo": "…", "error": "…"}
"""
import json
import os
import re
import shutil
import sys
import tempfile


def salir(datos):
    sys.stdout.write(json.dumps(datos, ensure_ascii=False) + "\n")
    sys.stdout.flush()
    sys.exit(0)


try:
    import pymupdf
except ImportError:
    try:
        import fitz as pymupdf  # versiones anteriores a la 1.24.3
    except ImportError:
        salir({"ok": False, "codigo": "sin-pymupdf",
               "error": "Falta PyMuPDF, lo que guarda en el PDF: ejecuta la tarea «Instalar o actualizar la app TCEE»."})

RESPALDO = re.compile(r"^p(\d+)-([A-Za-z]+)-(-?[\d.]+),(-?[\d.]+),(-?[\d.]+),(-?[\d.]+)$")
OPACIDAD = 0.45                      # la de los subrayados de la Mesa (TCEE.swift, MesaMac.alfaSubrayado)
TINTA = (0.11, 0.11, 0.12)           # el texto de los cuadros de texto
FONDO_TEXTO = (1.0, 0.98, 0.86)      # su fondo, amarillo muy claro
AMARILLO = (0.949, 0.788, 0.298)     # #F2C94C
ROJO = (0.878, 0.192, 0.192)         # #E03131, el del tachado
PROPIOS = ("subrayado", "tachado", "encargo", "texto")


def color(hexa, defecto=AMARILLO):
    m = re.fullmatch(r"#?([0-9A-Fa-f]{6})", (hexa or "").strip())
    if not m:
        return defecto
    v = int(m.group(1), 16)
    return ((v >> 16 & 255) / 255, (v >> 8 & 255) / 255, (v & 255) / 255)


def numero(x):
    try:
        v = float(x)
    except (TypeError, ValueError):
        return None
    return v if v == v and abs(v) < 1e6 else None


def uno(v):
    """Con un decimal, igual que String(format: "%.1f") en TCEE.swift"""
    return "%.1f" % (v + 0.0)


class Pdf:
    def __init__(self, doc):
        self.doc = doc
        self.indice = None

    def rect_pdf(self, xref):
        """El /Rect tal como está en el PDF (espacio del PDF), normalizado; None si no se puede leer"""
        tipo, valor = self.doc.xref_get_key(xref, "Rect")
        if tipo != "array":
            return None
        try:
            x0, y0, x1, y1 = [float(x) for x in valor.strip("[] ").split()]
        except ValueError:
            return None
        return (min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1))

    def leer(self):
        """id → [(página, xref)] de las anotaciones que lee la Mesa (todas menos enlaces, campos y ventanitas)"""
        self.indice = {}
        for pno in range(self.doc.page_count):
            for a in self.doc[pno].annots():
                if a.type[1] in ("Link", "Widget", "Popup"):
                    continue
                clave = (a.info.get("id") or "").strip()
                if not clave:
                    r = self.rect_pdf(a.xref)
                    if r is None:
                        continue
                    clave = "p%d-%s-%s" % (pno + 1, a.type[1], ",".join(uno(v) for v in r))
                self.indice.setdefault(clave, []).append((pno, a.xref))

    def buscar(self, ident):
        """Las anotaciones (página, xref) de una marca que ya está en el PDF"""
        if self.indice is None:
            self.leer()
        if ident in self.indice:
            return list(self.indice[ident])
        m = RESPALDO.match(ident or "")
        if not m:
            return []
        pno, tipo = int(m.group(1)) - 1, m.group(2)
        buscado = [float(m.group(k)) for k in range(3, 7)]
        if not 0 <= pno < self.doc.page_count:
            return []
        hallados = []
        for a in self.doc[pno].annots():
            if a.type[1] != tipo:
                continue
            r = self.rect_pdf(a.xref)
            if r and all(abs(r[k] - buscado[k]) <= 1.0 for k in range(4)):
                hallados.append((pno, a.xref))
        return hallados

    def quitar(self, ident):
        """Borra las anotaciones de una marca; devuelve lo que tenían de autor y fecha, para conservarlo si se rehace"""
        datos = {}
        for pno, xref in self.buscar(ident):
            pagina = self.doc[pno]
            a = pagina.load_annot(xref)
            if a is None:
                continue
            if not datos:
                datos = {k: a.info.get(k) for k in ("title", "creationDate") if a.info.get(k)}
            pagina.delete_annot(a)
        if self.indice is not None:
            self.indice.pop(ident, None)
        return datos

    @staticmethod
    def zona(pagina, linea):
        """Una línea de la Mesa (espacio del PDF) en las coordenadas de PyMuPDF"""
        x, y, w, h = (numero(linea.get(k)) for k in ("x", "y", "ancho", "alto"))
        if None in (x, y, w, h) or w <= 0 or h <= 0:
            return None
        r = pymupdf.Rect(x, y, x + w, y + h) * pagina.transformation_matrix
        r.normalize()
        return r

    def poner(self, marca):
        ident = str(marca.get("id") or "").strip()
        tipo = marca.get("tipo") or "subrayado"
        comentario = str(marca.get("comentario") or "")
        if not ident:
            return 0
        if tipo not in PROPIOS:
            # de otro programa: solo su comentario
            hechas = 0
            for pno, xref in self.buscar(ident):
                pagina = self.doc[pno]   # una anotación de PyMuPDF solo vale mientras viva su página
                a = pagina.load_annot(xref)
                if a is not None:
                    a.set_info(content=comentario)
                    hechas += 1
            return hechas
        antes = self.quitar(ident)
        por_pagina = {}
        for linea in marca.get("lineas") or []:
            k = int(numero(linea.get("pagina")) or 0) - 1
            if 0 <= k < self.doc.page_count:
                por_pagina.setdefault(k, []).append(linea)
        hechas = 0
        for k in sorted(por_pagina):
            pagina = self.doc[k]
            zonas = [z for z in (self.zona(pagina, l) for l in por_pagina[k]) if z is not None]
            if not zonas:
                continue
            if tipo == "texto":
                a = self.cuadro(pagina, zonas[0], str(marca.get("texto") or ""))
            elif tipo == "tachado":
                a = pagina.add_strikeout_annot(quads=[z.quad for z in zonas])
                a.set_colors(stroke=color(marca.get("color"), ROJO))
            else:
                a = pagina.add_highlight_annot(quads=[z.quad for z in zonas])
                a.set_colors(stroke=color(marca.get("color")))
                a.set_opacity(OPACIDAD)
            if a is None:
                continue
            info = {"content": comentario if tipo != "texto" else str(marca.get("texto") or "")}
            info.update(antes)
            a.set_info(**info)
            a.update()
            self.doc.xref_set_key(a.xref, "NM", pymupdf.get_pdf_str(ident))
            hechas += 1
        return hechas

    @staticmethod
    def cuadro(pagina, zona, texto):
        try:
            return pagina.add_freetext_annot(zona, texto, fontsize=11, fontname="helv", text_color=TINTA,
                                             fill_color=FONDO_TEXTO, border_width=0)
        except TypeError:  # versiones sin border_width
            return pagina.add_freetext_annot(zona, texto, fontsize=11, fontname="helv", text_color=TINTA,
                                             fill_color=FONDO_TEXTO)


def guardar(doc, ruta, paginas):
    """Al final del fichero si se puede; si no, entero en un temporal que sustituye al de antes tras comprobarlo"""
    if doc.can_save_incrementally():
        doc.saveIncr()
        return True
    fd, temporal = tempfile.mkstemp(suffix=".pdf", prefix="tcee-mesa-")
    os.close(fd)
    try:
        doc.save(temporal, garbage=1, deflate=True)
        comprobado = pymupdf.open(temporal)
        bien = comprobado.page_count == paginas
        comprobado.close()
        if not bien:
            raise RuntimeError("el PDF guardado no tiene las mismas páginas")
        doc.close()
        try:
            os.replace(temporal, ruta)
        except OSError:
            shutil.copyfile(temporal, ruta)
            os.remove(temporal)
    finally:
        if os.path.exists(temporal):
            os.remove(temporal)
    return False


def main():
    if len(sys.argv) != 2:
        salir({"ok": False, "codigo": "uso", "error": "Uso: mesa_guardar.py <encargo.json>"})
    try:
        with open(sys.argv[1], encoding="utf-8") as f:
            encargo = json.load(f)
    except (OSError, ValueError) as e:
        salir({"ok": False, "codigo": "encargo", "error": "No se puede leer el encargo: %s" % e})
    ruta = encargo.get("pdf") or ""
    if not ruta.lower().endswith(".pdf") or not os.path.isfile(ruta):
        salir({"ok": False, "codigo": "ruta", "error": "No encuentro el PDF: %s" % ruta})
    try:
        doc = pymupdf.open(ruta)
    except Exception as e:  # noqa: BLE001 (cualquier fallo al abrir se cuenta igual)
        salir({"ok": False, "codigo": "pdf", "error": "No se puede abrir el PDF: %s" % e})
    if doc.needs_pass:
        salir({"ok": False, "codigo": "protegido", "error": "El PDF pide contraseña: la Mesa no puede guardar en él."})
    if doc.is_encrypted and not doc.permissions & pymupdf.PDF_PERM_ANNOTATE:
        salir({"ok": False, "codigo": "protegido", "error": "Quien hizo el PDF no deja anotarlo: la Mesa no guarda en él."})
    paginas = doc.page_count
    pdf = Pdf(doc)
    quitadas = puestas = 0
    try:
        for ident in encargo.get("quitar") or []:
            if pdf.buscar(str(ident)):
                pdf.quitar(str(ident))
                quitadas += 1
        for marca in encargo.get("poner") or []:
            if isinstance(marca, dict) and pdf.poner(marca):
                puestas += 1
        if not (puestas or quitadas):
            salir({"ok": True, "incremental": True, "puestas": 0, "quitadas": 0})
        incremental = guardar(doc, ruta, paginas)
    except Exception as e:  # noqa: BLE001
        salir({"ok": False, "codigo": "guardar", "error": "No se ha podido guardar en el PDF: %s" % e})
    salir({"ok": True, "incremental": incremental, "puestas": puestas, "quitadas": quitadas})


if __name__ == "__main__":
    main()
