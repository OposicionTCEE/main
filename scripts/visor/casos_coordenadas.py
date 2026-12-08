#!/usr/bin/env python3
"""Genera app/mac/Pruebas/CasosCoordenadas.swift: casos de coordenadas sacados de PDFium para las pruebas al instalar del
visor (VISOR.md §5 y §8). Con pypdfium2 crea páginas de prueba (cajas con y sin desplazamiento, con
origen negativo, los cuatro giros) y anota lo que dan FPDF_GetPageBoundingBox, FPDF_GetPageWidthF/HeightF,
FPDF_PageToDevice y FPDF_DeviceToPage; además, cómo normaliza PDFium valores raros de /Rotate (un PDF escrito a mano).
Antes de escribir nada comprueba que las fórmulas de app/mac/Visor/Coordenadas.swift, copiadas aquí en Python, dan lo mismo
que PDFium; si no, se para (exit 1) y no toca el fichero.

Uso: python3 -I scripts/visor/casos_coordenadas.py [--salida RUTA]   (por defecto, app/mac/Pruebas/CasosCoordenadas.swift)
"""
import argparse
import ctypes
import datetime
import os
import sys
import tempfile
from importlib import metadata

import pypdfium2 as pdfium
import pypdfium2.raw as pdfium_c

CAJAS = [(0, 0, 612, 792), (30, 50, 330, 450), (-100, -50, 500, 250), (0, 0, 595, 842)]
GIROS = (0, 90, 180, 270)
DISPOSITIVOS = [(1, (0, 0)), (10, (17, 23))]                 # (escala, origen)
FRACCIONES = [(0, 0), (1, 1), (0, 1), (1, 0), (0.5, 0.5), (0.137, 0.731)]
FUERA = (-12.5, 1.25)                                         # un punto fuera de la caja: las cuentas siguen igual
VALORES_ROTATE = [-90, 45, 135, 450, -270, 89, -45, 360, 271, -180]


# ---- Las fórmulas de Coordenadas.swift, en Python (si cambian allí, cambian aquí) ---------------------------------------
def normalizar(v):
    q = int(v / 90)              # división entera hacia cero, como en Swift y en C
    r = q - 4 * int(q / 4)       # resto con el signo del dividendo, como % en Swift y en C
    if r < 0:
        r += 4
    return r * 90


def a_vista(caja, giro, x, y):
    x0, y0, x1, y1 = caja
    if giro == 90:
        return y - y0, x - x0
    if giro == 180:
        return x1 - x, y - y0
    if giro == 270:
        return y1 - y, x1 - x
    return x - x0, y1 - y


def a_pdf(caja, giro, u, v):
    x0, y0, x1, y1 = caja
    if giro == 90:
        return x0 + v, y0 + u
    if giro == 180:
        return x1 - u, y0 + v
    if giro == 270:
        return x1 - v, y1 - u
    return x0 + u, y1 - v


def visto(caja, giro):
    w, h = caja[2] - caja[0], caja[3] - caja[1]
    return (w, h) if giro % 180 == 0 else (h, w)


# ---- PDFium -------------------------------------------------------------------------------------------------------------
def pagina(pdf, caja, giro):
    x0, y0, x1, y1 = caja
    p = pdf.new_page(x1 - x0 + 40, y1 - y0 + 40)
    p.set_mediabox(x0 - 20, y0 - 20, x1 + 20, y1 + 20)     # la caja efectiva es la CropBox, dentro de la MediaBox
    p.set_cropbox(x0, y0, x1, y1)
    p.set_rotation(giro)
    return p


def caja_efectiva(p):
    bb = pdfium_c.FS_RECTF()
    if not pdfium_c.FPDF_GetPageBoundingBox(p.raw, ctypes.byref(bb)):
        raise SystemExit('FPDF_GetPageBoundingBox falló')
    return (bb.left, bb.bottom, bb.right, bb.top)


def a_dispositivo_pdfium(p, ancho, alto, escala, origen, x, y):
    dx, dy = ctypes.c_int(), ctypes.c_int()
    pdfium_c.FPDF_PageToDevice(p.raw, origen[0], origen[1], int(round(ancho * escala)), int(round(alto * escala)), 0,
                               x, y, ctypes.byref(dx), ctypes.byref(dy))
    return dx.value, dy.value


def a_pdf_pdfium(p, ancho, alto, escala, origen, dx, dy):
    x, y = ctypes.c_double(), ctypes.c_double()
    pdfium_c.FPDF_DeviceToPage(p.raw, origen[0], origen[1], int(round(ancho * escala)), int(round(alto * escala)), 0,
                               dx, dy, ctypes.byref(x), ctypes.byref(y))
    return x.value, y.value


def giros_raros():
    """Un PDF escrito a mano con /Rotate raros y lo que PDFium hace con cada uno."""
    objs = ['<< /Type /Catalog /Pages 2 0 R >>',
            '<< /Type /Pages /Kids [%s] /Count %d >>' % (' '.join(f'{3 + i} 0 R' for i in range(len(VALORES_ROTATE))), len(VALORES_ROTATE))]
    objs += [f'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Rotate {v} >>' for v in VALORES_ROTATE]
    datos, desplaz = b'%PDF-1.4\n', []
    for i, o in enumerate(objs):
        desplaz.append(len(datos))
        datos += f'{i + 1} 0 obj\n{o}\nendobj\n'.encode()
    xref = len(datos)
    datos += f'xref\n0 {len(objs) + 1}\n0000000000 65535 f \n'.encode() + b''.join(f'{d:010d} 00000 n \n'.encode() for d in desplaz)
    datos += f'trailer\n<< /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n'.encode()
    with tempfile.NamedTemporaryFile(suffix='.pdf', delete=False) as f:
        f.write(datos)
    try:
        doc = pdfium.PdfDocument(f.name)
        return [(v, doc[i].get_rotation()) for i, v in enumerate(VALORES_ROTATE)]
    finally:
        os.unlink(f.name)


def main():
    ap = argparse.ArgumentParser()
    raiz = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument('--salida', default=os.path.join(raiz, 'app', 'mac', 'Pruebas', 'CasosCoordenadas.swift'))
    a = ap.parse_args()

    pdf = pdfium.PdfDocument.new()
    directos, inversos, recuadros, malos = [], [], [], []
    for caja in CAJAS:
        for giro in GIROS:
            p = pagina(pdf, caja, giro)
            efectiva = caja_efectiva(p)
            ancho, alto = pdfium_c.FPDF_GetPageWidthF(p.raw), pdfium_c.FPDF_GetPageHeightF(p.raw)
            if (ancho, alto) != visto(efectiva, giro) or p.get_rotation() != giro:
                malos.append(f'tamaño visto o giro: {caja} {giro}° → PDFium {ancho}×{alto}, fórmula {visto(efectiva, giro)}')
            x0, y0, x1, y1 = efectiva
            puntos = [(x0 + fx * (x1 - x0), y0 + fy * (y1 - y0)) for fx, fy in FRACCIONES] + [(x0 + FUERA[0], y0 + FUERA[1])]
            for escala, origen in DISPOSITIVOS:
                for x, y in puntos:
                    d = a_dispositivo_pdfium(p, ancho, alto, escala, origen, x, y)
                    u, v = a_vista(efectiva, giro, x, y)
                    esperado = (origen[0] + u * escala, origen[1] + v * escala)
                    if abs(esperado[0] - d[0]) > 0.51 or abs(esperado[1] - d[1]) > 0.51:
                        malos.append(f'directo {caja} {giro}° {(x, y)}: fórmula {esperado}, PDFium {d}')
                    directos.append((efectiva, giro, (ancho, alto), escala, origen, (x, y), d))
                for dx, dy in [(origen[0] + 7, origen[1] + 11), (origen[0] + int(ancho * escala) // 3, origen[1] + int(alto * escala) // 2),
                               (origen[0] + int(ancho * escala) - 1, origen[1] + int(alto * escala) - 1)]:
                    q = a_pdf_pdfium(p, ancho, alto, escala, origen, dx, dy)
                    e = a_pdf(efectiva, giro, (dx - origen[0]) / escala, (dy - origen[1]) / escala)
                    if abs(e[0] - q[0]) > 0.01 or abs(e[1] - q[1]) > 0.01:
                        malos.append(f'inverso {caja} {giro}° {(dx, dy)}: fórmula {e}, PDFium {q}')
                    inversos.append((efectiva, giro, escala, origen, (dx, dy), q))
                r = (x0 + 0.2 * (x1 - x0), y0 + 0.1 * (y1 - y0), x0 + 0.6 * (x1 - x0), y0 + 0.3 * (y1 - y0))
                c1 = a_dispositivo_pdfium(p, ancho, alto, escala, origen, r[0], r[1])
                c2 = a_dispositivo_pdfium(p, ancho, alto, escala, origen, r[2], r[3])
                recuadros.append((efectiva, giro, escala, origen, r, (min(c1[0], c2[0]), min(c1[1], c2[1]), abs(c1[0] - c2[0]), abs(c1[1] - c2[1]))))
    giros = giros_raros()
    for v, pdfium_giro in giros:
        if normalizar(v) != pdfium_giro:
            malos.append(f'/Rotate {v}: fórmula {normalizar(v)}, PDFium {pdfium_giro}')
    if malos:
        print('Las fórmulas no coinciden con PDFium; no se escribe nada:')
        for m in malos[:30]:
            print('  ' + m)
        return 1

    def n(v):
        s = ('%.6f' % float(v)).rstrip('0').rstrip('.')
        return '0' if s in ('-0', '') else s

    def rect(r):
        return f'rc({n(r[0])}, {n(r[1])}, {n(r[2] - r[0])}, {n(r[3] - r[1])})'

    def punto(p):
        return f'pt({n(p[0])}, {n(p[1])})'

    try:
        v = metadata.version('pypdfium2')
    except metadata.PackageNotFoundError:
        v = '?'
    origen = f'PDFium {pdfium.PDFIUM_INFO}, pypdfium2 {v}, {datetime.date.today().isoformat()}'
    lineas = [
        '// Generado por scripts/visor/casos_coordenadas.py: no editar a mano (se rehace con ese script).',
        f'// Casos sacados de {origen}.',
        '// Directos: FPDF_PageToDevice (PDFium redondea a enteros); inversos: FPDF_DeviceToPage; recuadros: dos esquinas con',
        '// FPDF_PageToDevice; giros: lo que hace PDFium con valores raros de /Rotate. Los usa app/mac/Pruebas/PruebasCoordenadas.swift.',
        '',
        'import CoreGraphics',
        '',
        '// Una sola firma por constructor (y no las tres de CGRect, CGPoint y CGSize): el compilador resuelve rápido cientos de casos.',
        'private func rc(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat) -> CGRect { CGRect(x: x, y: y, width: ancho, height: alto) }',
        'private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }',
        'private func tm(_ ancho: CGFloat, _ alto: CGFloat) -> CGSize { CGSize(width: ancho, height: alto) }',
        '',
        f'let origenCasosCoordenadas = "{origen}"',
        '',
        'let casosCoordenadas: [CasoCoordenadas] = [',
    ]
    for caja, giro, (ancho, alto), escala, orig, p, d in directos:
        lineas.append(f'    CasoCoordenadas(caja: {rect(caja)}, giro: {giro}, visto: tm({n(ancho)}, {n(alto)}), '
                      f'escala: {n(escala)}, origen: {punto(orig)}, pdf: {punto(p)}, dispositivo: {punto(d)}),')
    lineas += [']', '', 'let casosInversos: [CasoInverso] = [']
    for caja, giro, escala, orig, d, q in inversos:
        lineas.append(f'    CasoInverso(caja: {rect(caja)}, giro: {giro}, escala: {n(escala)}, origen: {punto(orig)}, '
                      f'dispositivo: {punto(d)}, pdf: {punto(q)}),')
    lineas += [']', '', 'let casosRecuadro: [CasoRecuadro] = [']
    for caja, giro, escala, orig, r, dr in recuadros:
        lineas.append(f'    CasoRecuadro(caja: {rect(caja)}, giro: {giro}, escala: {n(escala)}, origen: {punto(orig)}, '
                      f'pdf: {rect(r)}, dispositivo: rc({n(dr[0])}, {n(dr[1])}, {n(dr[2])}, {n(dr[3])})),')
    lineas += [']', '', '/// (valor de /Rotate en el fichero, giro que usa PDFium)', 'let casosGiro: [(Int, Int)] = [']
    lineas += [f'    ({v}, {g}),' for v, g in giros]
    lineas += [']', '']
    os.makedirs(os.path.dirname(a.salida), exist_ok=True)
    with open(a.salida, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lineas))
    print(f'{a.salida}: {len(directos)} directos, {len(inversos)} inversos, {len(recuadros)} recuadros y {len(giros)} giros ({origen})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
