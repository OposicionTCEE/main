#!/usr/bin/env python3
"""Genera app/mac/Pruebas/CasosMarcas.swift (0.48, F4; VISOR.md §7b): un PDF de prueba con anotaciones como las de Acrobat,
Vista Previa y la Mesa, y lo que el motor tiene que dar con él:
  - las marcas de la página 1 con el dibujo de la Mesa (DocumentoPDFium.marcas: el color, el de la Mesa);
  - las del documento con el color de su programa (MotorPDFium.leerMarcas), ya juntas como Marcas.juntar;
  - la geometría de las páginas con marcas;
  - unos píxeles de la página 1 dibujada con el dibujo de la Mesa (AnotacionesPDFium.homogeneizar) y cuántas cambia.
El texto va con la fuente Tipo 3 de casos_motor.py (sus glifos, dentro del PDF: nada depende de las fuentes del ordenador).
Hace con pypdfium2 lo mismo que AnotacionesPDFium en app/mac/Visor/Motor.swift. Los colores de la Mesa de las marcas de
prueba van aquí escritos (la regla, ColorMarca, la prueban sus casos en PruebasMarcas.swift y en app/pruebas/ver_mesa.js).
Hay que correrlo con el Python de scripts/visor/pdfium_nube.sh (la misma versión de PDFium que la app; si no, se para).

Uso: /tmp/venv-pdfium/bin/python -I scripts/visor/casos_marcas.py [--salida RUTA] [--pdf RUTA]
"""
import argparse
import base64
import ctypes
import datetime
import os
import sys
import tempfile
from importlib import metadata

import pypdfium2 as pdfium
import pypdfium2.raw as c

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import casos_motor  # noqa: E402  (la fuente Tipo 3, `literal` y la versión fijada)

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TAM = 12
# Los colores de la Mesa de las marcas de prueba (ColorMarca.paraDibujar): (r, g, b, alfa de 0 a 255)
MESA = {
    'tcee-1': (0xF2, 0xC9, 0x4C, 115),      # resaltado #FFC100 (el amarillo de Acrobat) → el amarillo de la Mesa, 0,45
    'subrayado': (0xE0, 0x31, 0x31, 255),   # subrayado #DB3425 → el rojo de la Mesa (sus rayas)
    'tcee-3': (0xE0, 0x31, 0x31, 255),      # tachado #F86464 → siempre el rojo de la Mesa
    'mensaje-1': (0xD6, 0x33, 0x6C, 115),   # resaltado con «Mensaje para un agente…» → magenta
    'oculta': (0x6F, 0xCF, 0x97, 115),      # resaltado escondido (#00CC66, verde) → el verde de la Mesa (no se ve)
}


def ancho(s):
    """El ancho de un texto con la fuente Tipo 3, en puntos"""
    total = 0
    for ch in s:
        k = ord(ch.encode('cp1252'))
        total += casos_motor.FORMAS[casos_motor.GLIFOS[k][1]][0]
    return total * TAM / 1000


def renglon(x, base, s, mas=14):
    """El cuadrilátero de un renglón (con `mas` puntos de más a la derecha) y su recuadro: (quad, rect)"""
    x0, x1, y0, y1 = x - 2, x + ancho(s) + mas, base - 4, base + 11
    return (x0, y1, x1, y1, x0, y0, x1, y0), (x0, y0, x1, y1)


def pdf_de_prueba():
    objetos = []

    def nuevo(contenido):
        objetos.append(contenido)
        return len(objetos)

    def flujo(contenido, extra=b''):
        return b'<< /Length %d %s>>\nstream\n' % (len(contenido), extra) + contenido + b'\nendstream'

    def num(v):
        return ('%.3f' % v).rstrip('0').rstrip('.').encode('ascii')

    def arr(vs):
        return b'[' + b' '.join(num(v) for v in vs) + b']'

    catalogo = nuevo(None)
    arbol = nuevo(None)
    # la fuente Tipo 3 de casos_motor.py
    procs = {}
    for forma, (av, caja) in casos_motor.FORMAS.items():
        if caja is None:
            cc = b'%d 0 0 0 0 0 d1' % av
        else:
            x0, y0, x1, y1 = caja
            cc = b'%d 0 %d %d %d %d d1 %d %d %d %d re f' % (av, x0, y0, x1, y1, x0, y0, x1 - x0, y1 - y0)
        procs[forma] = nuevo(flujo(cc))
    glifos = casos_motor.GLIFOS
    con_unicode = [k for k in sorted(glifos) if glifos[k][0] != casos_motor.SIN_UNICODE]
    pares = ''.join(f'<{k:02X}> <{ord(bytes([k]).decode("cp1252")):04X}>\n' for k in con_unicode)
    cmap = ('/CIDInit /ProcSet findresource begin 12 dict begin begincmap /CIDSystemInfo << /Registry (Adobe) '
            '/Ordering (UCS) /Supplement 0 >> def /CMapName /Adobe-Identity-UCS def /CMapType 2 def '
            f'1 begincodespacerange <00> <FF> endcodespacerange {len(con_unicode)} beginbfchar\n{pares}endbfchar '
            'endcmap CMapName currentdict /CMap defineresource pop end end')
    unicode_ = nuevo(flujo(cmap.encode('ascii')))
    primero, ultimo = min(glifos), max(glifos)
    anchos = ' '.join(str(casos_motor.FORMAS[glifos[k][1]][0]) if k in glifos else '0' for k in range(primero, ultimo + 1))
    diferencias = ' '.join(f'{k} /{glifos[k][0]}' for k in sorted(glifos))
    nombres = ' '.join(f'/{nombre} {procs[forma]} 0 R' for nombre, forma in glifos.values())
    fuente = nuevo((f'<< /Type /Font /Subtype /Type3 /FontBBox [0 -250 1000 800] /FontMatrix [0.001 0 0 0.001 0 0] '
                    f'/CharProcs << {nombres} >> /Encoding << /Type /Encoding /Differences [{diferencias}] >> '
                    f'/FirstChar {primero} /LastChar {ultimo} /Widths [{anchos}] '
                    f'/ToUnicode {unicode_} 0 R /Resources << >> >>').encode('ascii'))
    recursos = b'/Resources << /Font << /F1 %d 0 R >> >>' % fuente

    def texto(renglones):
        return '\n'.join(f'BT /F1 {TAM} Tf {x} {y} Td {casos_motor.literal(s)} Tj ET' for x, y, s in renglones).encode('latin-1')

    r1 = [(20, 150, 'Una linea resaltada'), (20, 130, 'otra linea resaltada'), (20, 100, 'una linea de rasgo'),
          (20, 70, 'una linea cortada'), (160, 125, 'un recado')]
    r2 = [(20, 150, 'segunda linea cortada')]
    f1 = nuevo(flujo(texto(r1)))
    f2 = nuevo(flujo(texto(r2)))
    p1, p2 = nuevo(None), nuevo(None)

    q1a, c1a = renglon(20, 150, 'Una linea resaltada')
    q1b, c1b = renglon(20, 130, 'otra linea resaltada')
    rect1 = (min(c1a[0], c1b[0]), min(c1a[1], c1b[1]), max(c1a[2], c1b[2]), max(c1a[3], c1b[3]))
    # el dibujo propio de un resaltado de Acrobat: un formulario con el color y la opacidad (multiplicando)
    dibujo = (b'/G0 gs 1 0.757 0 rg %s %s %s %s re f %s %s %s %s re f'
              % (num(c1a[0]), num(c1a[1]), num(c1a[2] - c1a[0]), num(c1a[3] - c1a[1]),
                 num(c1b[0]), num(c1b[1]), num(c1b[2] - c1b[0]), num(c1b[3] - c1b[1])))
    ap1 = nuevo(flujo(dibujo, b'/Type /XObject /Subtype /Form /BBox %s /Resources << /ExtGState << /G0 << /BM /Multiply '
                              b'/CA 0.4 /ca 0.4 >> >> >> ' % arr(rect1)))
    anotaciones = []

    def anot(cuerpo):
        k = nuevo(b'<< /Type /Annot ' + cuerpo + b' >>')
        anotaciones.append(k)
        return k

    resaltado = anot(b'/Subtype /Highlight /NM (tcee-1) /Rect %s /QuadPoints %s /C [1 0.757 0] /CA 0.4 '
                     b'/Contents (Un comentario) /T (Ana) /AP << /N %d 0 R >>' % (arr(rect1), arr(q1a + q1b), ap1))
    q2, c2 = renglon(20, 100, 'una linea de rasgo')
    anot(b'/Subtype /Underline /Rect %s /QuadPoints %s /C [0.859 0.204 0.145]' % (arr(c2), arr(q2)))
    q3, c3 = renglon(20, 70, 'una linea cortada')
    anot(b'/Subtype /StrikeOut /NM (tcee-3) /Rect %s /QuadPoints %s /C [0.973 0.392 0.392]' % (arr(c3), arr(q3)))
    q4, c4 = renglon(160, 125, 'un recado', mas=40)
    anot(b'/Subtype /Highlight /NM (mensaje-1) /Rect %s /QuadPoints %s /C [1 0.757 0] '
         b'/Contents (Mensaje para un agente [3.A.43]: mira esto)' % (arr(c4), arr(q4)))
    q5 = (200, 112, 285, 112, 200, 92, 285, 92)
    anot(b'/Subtype /Highlight /NM (oculta) /F 2 /Rect [200 92 285 112] /QuadPoints %s /C [0 0.8 0.4]' % arr(q5))
    anot(b'/Subtype /FreeText /Rect [200 160 290 190] /DA (/Helv 11 Tf 0.11 0.11 0.12 rg) /Contents (Hola, caja)')
    anot(b'/Subtype /Text /Rect [270 10 290 30] /Name /Comment /Contents (Una nota) /C [1 1 0]')
    anot(b'/Subtype /Ink /Rect [200 20 250 60] /InkList [[200 20 250 60]] /C [0 0 1] /BS << /W 2 >>')
    anot(b'/Subtype /Popup /Rect [100 10 180 50] /Parent %d 0 R' % resaltado)
    anot(b'/Subtype /Link /Rect [0 0 10 10] /Border [0 0 0] /Dest [%d 0 R /Fit]' % p2)
    q6, c6 = renglon(20, 150, 'segunda linea cortada')
    tachado2 = nuevo(b'<< /Type /Annot /Subtype /StrikeOut /NM (tcee-3) /Rect %s /QuadPoints %s /C [0.973 0.392 0.392] >>'
                     % (arr(c6), arr(q6)))
    objetos[p1 - 1] = (b'<< /Type /Page /Parent %d 0 R /MediaBox [0 0 300 200] /Contents %d 0 R /Annots [%s] '
                       % (arbol, f1, b' '.join(b'%d 0 R' % k for k in anotaciones)) + recursos + b' >>')
    objetos[p2 - 1] = (b'<< /Type /Page /Parent %d 0 R /MediaBox [0 0 300 200] /Contents %d 0 R /Annots [%d 0 R] '
                       % (arbol, f2, tachado2) + recursos + b' >>')
    objetos[catalogo - 1] = b'<< /Type /Catalog /Pages %d 0 R >>' % arbol
    objetos[arbol - 1] = b'<< /Type /Pages /Kids [%d 0 R %d 0 R] /Count 2 >>' % (p1, p2)

    salida = bytearray(b'%PDF-1.4\n')
    posiciones = []
    for i, o in enumerate(objetos, 1):
        posiciones.append(len(salida))
        salida += b'%d 0 obj\n' % i + o + b'\nendobj\n'
    xref = len(salida)
    salida += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objetos) + 1)
    for p in posiciones:
        salida += b'%010d 00000 n \n' % p
    salida += b'trailer\n<< /Size %d /Root %d 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objetos) + 1, catalogo, xref)
    puntos = {
        # (x, y) del PDF donde mirar el color: en cada marca, a la derecha de su texto (sin letras debajo)
        'resaltado': (c1a[2] - 6, 156),
        'mensaje': (c4[2] - 10, 130),
        'oculta': (240, 100),
    }
    return bytes(salida), puntos


# ---------------------------------------------------------------- lo mismo que AnotacionesPDFium (Motor.swift)
CLASES = {c.FPDF_ANNOT_HIGHLIGHT: 'Highlight', c.FPDF_ANNOT_UNDERLINE: 'Underline', c.FPDF_ANNOT_STRIKEOUT: 'StrikeOut',
          c.FPDF_ANNOT_FREETEXT: 'FreeText', c.FPDF_ANNOT_TEXT: 'Text', c.FPDF_ANNOT_SQUIGGLY: 'Squiggly',
          c.FPDF_ANNOT_INK: 'Ink', c.FPDF_ANNOT_SQUARE: 'Square', c.FPDF_ANNOT_CIRCLE: 'Circle', c.FPDF_ANNOT_LINE: 'Line',
          c.FPDF_ANNOT_POLYGON: 'Polygon', c.FPDF_ANNOT_POLYLINE: 'PolyLine', c.FPDF_ANNOT_STAMP: 'Stamp',
          c.FPDF_ANNOT_CARET: 'Caret'}
TIPOS = {'Highlight': 'resaltado', 'Underline': 'subrayado', 'StrikeOut': 'tachado', 'FreeText': 'texto', 'Text': 'nota'}
DE_LINEAS = {'resaltado', 'subrayado', 'tachado'}


def texto_de(a, clave):
    n = c.FPDFAnnot_GetStringValue(a, clave.encode('utf-8'), None, 0)
    if n <= 2:
        return ''
    buf = (c.FPDF_WCHAR * (n // 2 + 1))()
    c.FPDFAnnot_GetStringValue(a, clave.encode('utf-8'), buf, (n // 2 + 1) * 2)
    unidades = []
    for u in buf:
        if u == 0:
            break
        unidades.append(u)
    return b''.join(u.to_bytes(2, 'little') for u in unidades).decode('utf-16-le', 'replace')


def caja_de(a):
    r = c.FS_RECTF()
    if not c.FPDFAnnot_GetRect(a, ctypes.byref(r)):
        return None
    return (min(r.left, r.right), min(r.bottom, r.top), max(r.left, r.right), max(r.bottom, r.top))


def renglones_de(a):
    res = []
    for k in range(min(c.FPDFAnnot_CountAttachmentPoints(a), 2000)):
        q = c.FS_QUADPOINTSF()
        if c.FPDFAnnot_GetAttachmentPoints(a, k, ctypes.byref(q)):
            xs, ys = [q.x1, q.x2, q.x3, q.x4], [q.y1, q.y2, q.y3, q.y4]
            if max(xs) > min(xs) and max(ys) > min(ys):
                res.append((min(xs), min(ys), max(xs), max(ys)))
    return res


def hexa(r, g, b):
    return '#%02X%02X%02X' % (min(r, 255), min(g, 255), min(b, 255))


def del_dibujo(objetos, nivel):
    for o in objetos:
        t = c.FPDFPageObj_GetType(o)
        if t == c.FPDF_PAGEOBJ_PATH:
            modo, trazo = ctypes.c_int(), ctypes.c_int()
            if not c.FPDFPath_GetDrawMode(o, ctypes.byref(modo), ctypes.byref(trazo)):
                continue
            R, G, B, A = (ctypes.c_uint() for _ in range(4))
            if modo.value and c.FPDFPageObj_GetFillColor(o, *(ctypes.byref(x) for x in (R, G, B, A))):
                return hexa(R.value, G.value, B.value)
            if trazo.value and c.FPDFPageObj_GetStrokeColor(o, *(ctypes.byref(x) for x in (R, G, B, A))):
                return hexa(R.value, G.value, B.value)
        elif t == c.FPDF_PAGEOBJ_FORM and nivel < 4:
            hijos = [c.FPDFFormObj_GetObject(o, i) for i in range(min(c.FPDFFormObj_CountObjects(o), 64))]
            r = del_dibujo([h for h in hijos if h], nivel + 1)
            if r:
                return r
    return None


def color_de(a):
    R, G, B, A = (ctypes.c_uint() for _ in range(4))
    if c.FPDFAnnot_GetColor(a, c.FPDFANNOT_COLORTYPE_Color, *(ctypes.byref(x) for x in (R, G, B, A))):
        return hexa(R.value, G.value, B.value)
    objetos = [c.FPDFAnnot_GetObject(a, i) for i in range(min(c.FPDFAnnot_GetObjectCount(a), 64))]
    return del_dibujo([o for o in objetos if o], 0) or ''


def texto_debajo(tp, cajas):
    partes = []
    for x0, y0, x1, y1 in cajas[:400]:
        n = c.FPDFText_GetBoundedText(tp, x0, y1, x1, y0, None, 0)
        if n <= 0:
            continue
        buf = (ctypes.c_ushort * (n + 1))()
        m = c.FPDFText_GetBoundedText(tp, x0, y1, x1, y0, buf, n + 1)
        unidades = []
        for u in list(buf)[:max(0, m)]:
            if u == 0:
                break
            unidades.append(u)
        t = b''.join(u.to_bytes(2, 'little') for u in unidades).decode('utf-16-le', 'replace').strip()
        if t:
            partes.append(t)
    return ' '.join(partes)


def uno(v):
    return '%.1f' % (v + 0.0)


def letra_de_da(da):
    partes = da.split()
    tamano = color = None
    for i, x in enumerate(partes):
        try:
            if x == 'Tf' and i >= 1 and 0 < float(partes[i - 1]) < 1000:
                tamano = float(partes[i - 1])
            if x == 'rg' and i >= 3:
                rgb = [float(v) for v in partes[i - 3:i]]
                color = hexa(*[max(0, min(255, int(round(v * 255)))) for v in rgb])
            if x == 'g' and i >= 1:
                v = float(partes[i - 1])
                color = hexa(*[max(0, min(255, int(round(v * 255))))] * 3)
        except ValueError:
            pass
    return tamano, color


def leer(p, pagina):
    res, con_texto = [], []
    for i in range(min(c.FPDFPage_GetAnnotCount(p), 5000)):
        a = c.FPDFPage_GetAnnot(p, i)
        if not a:
            continue
        try:
            clase = CLASES.get(c.FPDFAnnot_GetSubtype(a))
            tipo = TIPOS.get(clase, 'otra') if clase else None
            rect = caja_de(a)
            if not clase or rect is None:
                continue
            nm = texto_de(a, 'NM').strip()
            ident = nm or 'p%d-%s-%s' % (pagina, clase, ','.join(uno(v) for v in rect))
            cajas = [rect]
            if tipo in DE_LINEAS:
                cajas = renglones_de(a) or cajas
            m = {'id': ident, 'clase': clase, 'tipo': tipo, 'lineas': [(pagina, cj) for cj in cajas], 'color': color_de(a),
                 'comentario': texto_de(a, 'Contents'), 'texto': '', 'autor': texto_de(a, 'T'), 'tamano': None,
                 'oculta': bool(c.FPDFAnnot_GetFlags(a) & 2)}
            if tipo == 'texto':
                m['texto'], m['comentario'] = m['comentario'], ''
                tam, col = letra_de_da(texto_de(a, 'DA'))
                m['tamano'] = tam if tam is not None else 12
                m['color'] = col or ''
            if tipo in DE_LINEAS:
                con_texto.append((len(res), cajas))
            res.append(m)
        finally:
            c.FPDFPage_CloseAnnot(a)
    if con_texto:
        tp = c.FPDFText_LoadPage(p)
        for k, cajas in con_texto:
            res[k]['texto'] = texto_debajo(tp, cajas)
        c.FPDFText_ClosePage(tp)
    return res


def homogeneizar(p):
    """Como AnotacionesPDFium.homogeneizar, con los colores de MESA (aquí escritos; la regla se prueba aparte)"""
    hechas = 0
    for i in range(c.FPDFPage_GetAnnotCount(p)):
        a = c.FPDFPage_GetAnnot(p, i)
        try:
            clase = CLASES.get(c.FPDFAnnot_GetSubtype(a))
            if clase not in ('Highlight', 'Underline', 'StrikeOut'):
                continue
            ident = texto_de(a, 'NM').strip() or 'subrayado'
            r, g, b, al = MESA[ident]
            if c.FPDFAnnot_SetAP(a, c.FPDF_ANNOT_APPEARANCEMODE_NORMAL, None) and \
                    c.FPDFAnnot_SetColor(a, c.FPDFANNOT_COLORTYPE_Color, r, g, b, al):
                hechas += 1
        finally:
            c.FPDFPage_CloseAnnot(a)
    return hechas


def juntar(sueltas):
    lista, sitio = [], {}
    for m in sueltas:
        if m['id'] in sitio:
            e = lista[sitio[m['id']]]
            e['lineas'] = e['lineas'] + m['lineas']
            if m['texto']:
                e['texto'] = (e['texto'] + ' ' if e['texto'] else '') + m['texto']
            continue
        sitio[m['id']] = len(lista)
        lista.append(dict(m))
    return lista


def geometria(p):
    r = c.FS_RECTF()
    c.FPDF_GetPageBoundingBox(p, ctypes.byref(r))
    return (min(r.left, r.right), min(r.bottom, r.top), max(r.left, r.right), max(r.bottom, r.top)), c.FPDFPage_GetRotation(p) * 90


# ---------------------------------------------------------------- Swift
def cadena(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def n2(v):
    return ('%.4f' % v).rstrip('0').rstrip('.')


def marca_swift(m):
    lineas = ', '.join(f'li({p}, {n2(x0)}, {n2(y0)}, {n2(x1)}, {n2(y1)})' for p, (x0, y0, x1, y1) in m['lineas'])
    tam = 'nil' if m['tamano'] is None else n2(m['tamano'])
    return (f'    ma({cadena(m["id"])}, {cadena(m["clase"])}, {cadena(m["tipo"])}, [{lineas}], {cadena(m["color"])},\n'
            f'       {cadena(m["comentario"])}, {cadena(m["texto"])}, {cadena(m["autor"])}, {tam}, {str(m["oculta"]).lower()}),')


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--salida', default=os.path.join(RAIZ, 'app', 'mac', 'Pruebas', 'CasosMarcas.swift'))
    ap.add_argument('--pdf', help='guardar también el PDF de prueba aquí, para mirarlo')
    a = ap.parse_args()
    if str(pdfium.PDFIUM_INFO) != casos_motor.version_fijada():
        sys.exit(f'Este PDFium es {pdfium.PDFIUM_INFO} y la app usa {casos_motor.version_fijada()} (app/mac/pdfium.conf): '
                 'corre el script con el Python de scripts/visor/pdfium_nube.sh.')
    datos, puntos = pdf_de_prueba()
    if a.pdf:
        with open(a.pdf, 'wb') as f:
            f.write(datos)
    with tempfile.NamedTemporaryFile(suffix='.pdf', delete=False) as f:
        f.write(datos)
        ruta = f.name
    # 1) el documento con el color de su programa (otro FPDF_DOCUMENT, como MotorPDFium.leerMarcas)
    doc = c.FPDF_LoadDocument(ruta.encode(), None)
    sueltas, geometrias = [], {}
    for k in range(c.FPDF_GetPageCount(doc)):
        p = c.FPDF_LoadPage(doc, k)
        suyas = leer(p, k + 1)
        if suyas:
            sueltas += suyas
            geometrias[k + 1] = geometria(p)
        c.FPDF_ClosePage(p)
    c.FPDF_CloseDocument(doc)
    documento = juntar(sueltas)
    # 2) la página 1 con el dibujo de la Mesa (DocumentoPDFium: al cargarla, homogeneizar; luego, leer y dibujar)
    pdf = pdfium.PdfDocument(ruta)
    p = pdf[0]
    hechas = homogeneizar(p.raw)
    pagina1 = leer(p.raw, 1)
    escala = 2
    img = p.render(scale=escala, may_draw_forms=False, draw_annots=True).to_pil().convert('RGB')
    alto = p.get_height()
    pixeles = []
    for nombre, (x, y) in puntos.items():
        px, py = int(x * escala), int((alto - y) * escala)
        pixeles.append((nombre, px, py) + img.getpixel((px, py)))
    pdf.close()
    os.unlink(ruta)

    # lo que el PDF tiene que tener para que las pruebas prueben algo
    tipos = sorted({m['tipo'] for m in documento})
    if (tipos != ['nota', 'otra', 'resaltado', 'subrayado', 'tachado', 'texto'] or len(documento) != 8 or hechas != 5
            or len([m for m in documento if m['id'] == 'tcee-3'][0]['lineas']) != 2
            or [m['color'] for m in documento if m['id'] == 'tcee-1'] != ['#FFC100']
            or [m['color'] for m in pagina1 if m['id'] == 'tcee-1'] != ['#F2C94C']
            or not [m for m in documento if m['id'] == 'tcee-1'][0]['texto'].startswith('Una linea resaltada')):
        sys.exit(f'El PDF de prueba de las marcas ya no da lo previsto: {tipos}, {len(documento)} marcas, {hechas} cambiadas, '
                 f'{[(m["id"], m["color"], m["texto"]) for m in documento]}')
    hoy = datetime.date.today().isoformat()
    origen = f'PDFium {pdfium.PDFIUM_INFO}, pypdfium2 {metadata.version("pypdfium2")}, {hoy}'
    b64 = base64.b64encode(datos).decode('ascii')
    s = ['// Generado por scripts/visor/casos_marcas.py: no editar a mano (se rehace con ese script).',
         f'// Casos sacados de {origen}.',
         '// 0.48 (F4): el PDF de prueba de las marcas (dos páginas con anotaciones como las de Acrobat, Vista Previa y la Mesa)',
         '// y lo que el motor tiene que dar con él. Los usa app/mac/Pruebas/PruebasMarcas.swift.',
         '',
         'import CoreGraphics',
         '',
         'private func li(_ p: Int, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> LineaMarca {',
         '    LineaMarca(pagina: p, caja: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))',
         '}',
         'private func ma(_ id: String, _ clase: String, _ tipo: String, _ lineas: [LineaMarca], _ color: String, _ comentario: String,',
         '                _ texto: String, _ autor: String, _ tamano: Double?, _ oculta: Bool) -> MarcaPDF {',
         '    MarcaPDF(id: id, clase: clase, tipo: tipo, lineas: lineas, color: color, comentario: comentario, texto: texto,',
         '             autor: autor, tamano: tamano, oculta: oculta)',
         '}',
         '',
         f'let origenCasosMarcas = {cadena(origen)}',
         '',
         'let pdfMarcasBase64 = ""']
    s += [f'    + "{b64[i:i + 100]}"' for i in range(0, len(b64), 100)]
    s += ['', '/// MotorPDFium.leerMarcas de las dos páginas, ya juntas (Marcas.juntar): el color, el de su programa',
          'let marcasDocumentoPrueba: [MarcaPDF] = [']
    s += [marca_swift(m) for m in documento]
    s += [']', '', '/// DocumentoPDFium.marcas(pagina: 1): el color de los resaltados, subrayados y tachados, ya el de la Mesa',
          'let marcasPagina1Prueba: [MarcaPDF] = [']
    s += [marca_swift(m) for m in pagina1]
    s += [']', '', '/// La geometría de las páginas con marcas: caja efectiva y giro',
          'let geometriasMarcasPrueba: [Int: GeometriaPagina] = [']
    for k in sorted(geometrias):
        (x0, y0, x1, y1), giro = geometrias[k]
        s.append(f'    {k}: GeometriaPagina(caja: CGRect(x: {n2(x0)}, y: {n2(y0)}, width: {n2(x1 - x0)}, height: {n2(y1 - y0)}), giro: {giro}),')
    s += [']', '', f'/// Las marcas de la página 1 que cambia AnotacionesPDFium.homogeneizar', f'let homogeneizadasPagina1Prueba = {hechas}', '',
          f'/// La página 1 dibujada a escala {escala} con el dibujo de la Mesa: (qué es, x, y, r, g, b) en píxeles desde arriba a la izquierda',
          f'let escalaPixelesMarcas = {escala}.0',
          'let pixelesMarcasPrueba: [(String, Int, Int, Int, Int, Int)] = [']
    s += [f'    ({cadena(n)}, {x}, {y}, {r}, {g}, {b}),' for n, x, y, r, g, b in pixeles]
    s += [']', '']
    with open(a.salida, 'w', encoding='utf-8') as f:
        f.write('\n'.join(s))
    print(f'{a.salida}: {len(documento)} marcas del documento, {len(pagina1)} de la página 1, {hechas} cambiadas; '
          f'píxeles {[(n, r, g, b) for n, _, _, r, g, b in pixeles]}')


if __name__ == '__main__':
    main()
