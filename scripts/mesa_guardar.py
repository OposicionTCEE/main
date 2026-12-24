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

  marca: {"id", "tipo": resaltado | subrayado | tachado | mensaje | texto | nota | trazo | otra, "color": "#RRGGBB",
          "lineas": [{"pagina", "x", "y", "ancho", "alto"}], "comentario", "texto", "tamano"}
    · coordenadas de PDFKit: puntos, con el origen abajo a la izquierda de la página sin girar (el espacio del propio PDF);
    · resaltado y mensaje (para un agente, en magenta): resaltado translúcido; subrayado y tachado: una raya del color que llegue;
      el comentario va en la propia marca (/Contents), como en Acrobat;
    · texto: un cuadro de texto sin fondo ni borde, en Helvetica de «tamano» puntos («texto» es lo que dice; su primera línea da
      el sitio y el ancho; si el texto no cabe, el cuadro crece hacia abajo);
    · nota: una nota nueva (el icono de comentario, con su esquina de arriba a la izquierda donde diga su primera línea); si ya
      estaba en el PDF, cambia su comentario y, si se ha movido (0.11), su sitio (su primera línea es su recuadro);
    · trazo (0.61, lo escrito a mano con el Apple Pencil): una anotación Ink. Lleva además "trazos": [[[x, y], …], …] (cada
      trazo, sus puntos, en el mismo espacio que «lineas»; de 1 a 10 000 puntos en total, cada trazo con uno por lo menos),
      "grosor" (puntos del PDF, más de 0 y hasta 200; si falta, 2.5) y "opacidad" (más de 0 y hasta 1; si falta, 1). De
      «lineas» solo cuenta la página de la primera (su recuadro, el que encierra los trazos, lo calcula MuPDF). Si un trazo
      está mal, no se guarda nada: {"ok": false, "codigo": "trazo", "error": …};
    · otra (anotaciones de otros programas): solo cambia su comentario. («encargo», de la 0.9, vale como mensaje.)
  Una marca que ya estaba en el PDF se reconoce por su /NM o, si no lo tiene, por el id que le da la Mesa al leerla:
  «p<página>-<Tipo>-<x0>,<y0>,<x1>,<y1>» (su /Rect, con un decimal; se admite 1 punto de diferencia).

Contesta con una sola línea JSON por la salida estándar:
  {"ok": true, "incremental": true|false, "puestas": n, "quitadas": n}  o  {"ok": false, "codigo": "…", "error": "…"}
"""
import json
import math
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
OPACIDAD = 0.45                      # la de los resaltados de la Mesa (TCEE.swift, MesaMac.alfaSubrayado)
TINTA = (0.11, 0.11, 0.12)           # el texto de los cuadros de texto (#1C1C1F)
LADO_NOTA = 20                       # el lado de una nota nueva (MesaMac.marcar e IconoNota.lado), en puntos
AMARILLO = (0.949, 0.788, 0.298)     # #F2C94C
MAGENTA = (0.839, 0.2, 0.424)        # #D6336C, el de los mensajes para un agente
ROJO = (0.878, 0.192, 0.192)         # #E03131
PROPIOS = ("resaltado", "subrayado", "tachado", "mensaje", "texto", "nota", "trazo")
TRAZO_PUNTOS = 10000                 # los puntos de una marca a mano, como mucho (0.61); lo mismo en guardar.c
GROSOR = 2.5                         # el de un trazo sin «grosor», en puntos del PDF
GROSOR_MAXIMO = 200
TRAZO_MAL = {                        # lo que se contesta, con el número de la marca en «poner» (desde 1); igual en guardar.c
    "sin-puntos": "Un trazo a mano sin puntos (la marca %d del encargo): no se ha guardado nada.",
    "demasiados": "Un trazo a mano con más de 10 000 puntos (la marca %d del encargo): no se ha guardado nada.",
    "mal-escrito": "Un trazo a mano mal escrito (la marca %d del encargo; «trazos» es una lista de trazos, y cada punto, "
                   "[x, y], dos números): no se ha guardado nada.",
    "grosor": "Un trazo a mano con un grosor raro (la marca %d del encargo; más de 0 y hasta 200 puntos): "
              "no se ha guardado nada.",
    "opacidad": "Un trazo a mano con una opacidad rara (la marca %d del encargo; más de 0 y hasta 1): no se ha guardado nada.",
}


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


def numero_trazo(v):
    """Un número de un trazo a mano: solo un número de verdad (ni un texto ni un booleano), finito y por debajo de 1e6; si
    no, None. Más estricto que numero() a propósito: guardar.c lee igual estos datos y nunca los pasa a Python (el iPad no lo
    tiene)"""
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        return None
    try:
        f = float(v)
    except OverflowError:
        return None
    return f if math.isfinite(f) and abs(f) < 1e6 else None


def revisar_trazos(encargo):
    """Los trazos a mano del encargo (0.61), antes de nada: el mensaje del primero que esté mal, o None si todos están bien.
    El mismo orden que guardar.c (revisar_trazos): los puntos, trazo a trazo (sin puntos, demasiados, mal escritos), el grosor
    y la opacidad"""
    poner = encargo.get("poner") if isinstance(encargo, dict) else None
    if not isinstance(poner, list):
        return None   # sin una lista no hay marcas (el resto lo dice main, como siempre)
    for k, marca in enumerate(poner, 1):
        if not isinstance(marca, dict) or marca.get("tipo") != "trazo":
            continue
        trazos = marca.get("trazos")
        if trazos is None or trazos == []:
            return TRAZO_MAL["sin-puntos"] % k
        if not isinstance(trazos, list):
            return TRAZO_MAL["mal-escrito"] % k
        total = 0
        for trazo in trazos:
            if not isinstance(trazo, list):
                return TRAZO_MAL["mal-escrito"] % k
            if not trazo:
                return TRAZO_MAL["sin-puntos"] % k
            total += len(trazo)
            if total > TRAZO_PUNTOS:
                return TRAZO_MAL["demasiados"] % k
            for p in trazo:
                if not isinstance(p, list) or len(p) != 2 or numero_trazo(p[0]) is None or numero_trazo(p[1]) is None:
                    return TRAZO_MAL["mal-escrito"] % k
        grosor = marca.get("grosor")
        if grosor is not None and not 0 < (numero_trazo(grosor) or 0) <= GROSOR_MAXIMO:
            return TRAZO_MAL["grosor"] % k
        opacidad = marca.get("opacidad")
        if opacidad is not None and not 0 < (numero_trazo(opacidad) or 0) <= 1:
            return TRAZO_MAL["opacidad"] % k
    return None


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
        tipo = marca.get("tipo") or "resaltado"
        if tipo == "encargo":
            tipo = "mensaje"
        comentario = str(marca.get("comentario") or "")
        if not ident:
            return 0
        if tipo not in PROPIOS or (tipo == "nota" and self.buscar(ident)):
            # de otro programa (o una nota que ya estaba): solo su comentario
            hechas = 0
            for pno, xref in self.buscar(ident):
                pagina = self.doc[pno]   # una anotación de PyMuPDF solo vale mientras viva su página
                a = pagina.load_annot(xref)
                if a is not None:
                    a.set_info(content=comentario)
                    if tipo == "nota":
                        # una nota arrastrada en la Mesa (0.11): a su sitio nuevo, en la misma página
                        lineas = [l for l in (marca.get("lineas") or []) if int(numero(l.get("pagina")) or 0) - 1 == pno]
                        z = self.zona(pagina, lineas[0]) if lineas else None
                        if z is not None and z.width > 1 and z.height > 1:
                            a.set_rect(z)
                    a.update()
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
            if tipo == "nota":
                a = self.nota(pagina, por_pagina[k][0], color(marca.get("color")))
            elif tipo == "trazo":
                a = self.trazo(pagina, marca)   # solo la página de la línea: un trazo recto tiene un recuadro sin ancho
            else:
                zonas = [z for z in (self.zona(pagina, l) for l in por_pagina[k]) if z is not None]
                if not zonas:
                    continue
                if tipo == "texto":
                    a = self.cuadro(pagina, zonas[0], str(marca.get("texto") or ""), numero(marca.get("tamano")) or 12,
                                    color(marca.get("color"), TINTA))
                elif tipo == "tachado":
                    a = pagina.add_strikeout_annot(quads=[z.quad for z in zonas])
                    a.set_colors(stroke=color(marca.get("color"), ROJO))
                elif tipo == "subrayado":
                    a = pagina.add_underline_annot(quads=[z.quad for z in zonas])
                    a.set_colors(stroke=color(marca.get("color")))
                else:   # resaltado y mensaje
                    a = pagina.add_highlight_annot(quads=[z.quad for z in zonas])
                    a.set_colors(stroke=MAGENTA if tipo == "mensaje" else color(marca.get("color")))
                    a.set_opacity(OPACIDAD)
            if a is None:
                continue
            info = {"content": str(marca.get("texto") or "") if tipo == "texto" else comentario}
            info.update(antes)
            a.set_info(**info)
            a.update()
            self.doc.xref_set_key(a.xref, "NM", pymupdf.get_pdf_str(ident))
            hechas += 1
            if tipo in ("texto", "nota", "trazo"):
                break   # un cuadro de texto, una nota o lo escrito a mano van en una sola página
        return hechas

    @staticmethod
    def cuadro(pagina, zona, texto, tamano, tinta):
        """Un cuadro de texto sin fondo ni borde. MuPDF no dibuja las líneas que no caben: si hace falta, crece hacia abajo"""
        tam = tamano if 4 <= tamano <= 96 else 12
        ancho = max(zona.width - 4, 10)
        lineas = 0
        for parrafo in (texto or " ").split("\n"):
            largo = pymupdf.get_text_length(parrafo, fontname="helv", fontsize=tam) if parrafo else 0
            lineas += max(1, math.ceil(largo / (ancho * 0.92)))
        alto = lineas * tam * 1.25 + 6
        if zona.height < alto:
            zona = pymupdf.Rect(zona.x0, zona.y0, zona.x1, zona.y0 + alto)
        try:
            return pagina.add_freetext_annot(zona, texto, fontsize=tam, fontname="helv", text_color=tinta,
                                             fill_color=None, border_width=0)
        except TypeError:  # versiones sin border_width
            return pagina.add_freetext_annot(zona, texto, fontsize=tam, fontname="helv", text_color=tinta, fill_color=None)

    @staticmethod
    def nota(pagina, linea, tinta):
        """Una nota (el icono de comentario de 20 × 20 puntos), con su esquina de arriba a la izquierda en (x, y + alto).
        PyMuPDF la hace de 16 × 16: se deja en 20 × 20, el tamaño con que la dibuja la Mesa (0.51, ida_vuelta_guardar.py)"""
        x, y, alto = (numero(linea.get(k)) for k in ("x", "y", "alto"))
        if None in (x, y):
            return None
        p = pymupdf.Point(x, y + (alto or 0)) * pagina.transformation_matrix
        a = pagina.add_text_annot(p, "", icon="Comment")
        a.set_rect(pymupdf.Rect(p.x, p.y, p.x + LADO_NOTA, p.y + LADO_NOTA))
        a.set_colors(stroke=tinta)
        return a

    @staticmethod
    def trazo(pagina, marca):
        """Lo escrito a mano (0.61): una anotación Ink con sus trazos, del color, el grosor (/BS /W) y la opacidad (/CA) que
        lleguen. Cada punto pasa del espacio del PDF a las coordenadas de PyMuPDF con la misma matriz que los recuadros de las
        otras marcas (zona); MuPDF hace su /Rect y su apariencia. revisar_trazos ya comprobó los datos"""
        m = pagina.transformation_matrix
        trazos = [[tuple(pymupdf.Point(float(p[0]), float(p[1])) * m) for p in t] for t in marca["trazos"]]
        grosor, opacidad = marca.get("grosor"), marca.get("opacidad")
        a = pagina.add_ink_annot(trazos)
        a.set_border(width=GROSOR if grosor is None else float(grosor))
        a.set_colors(stroke=color(marca.get("color"), TINTA))
        a.set_opacity(1.0 if opacidad is None else float(opacidad))
        return a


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
    mal = revisar_trazos(encargo)
    if mal:
        salir({"ok": False, "codigo": "trazo", "error": mal})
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
