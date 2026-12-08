#!/usr/bin/env python3
"""Genera app/mac/Pruebas/CasosPDFium.swift: el PDF de prueba del motor del visor y lo que PDFium tiene que dar con él
(puerta 0: VISOR.md §8 y §10). Desde la 0.16.

El PDF se escribe aquí a mano (dos páginas: la 1 sin girar, con texto en Helvetica y un rectángulo azul; la 2 con
/Rotate 90 y una CropBox dentro de la MediaBox) y va en el fichero generado en base64. Lo que debe salir (páginas, caja,
giro, tamaño visto, letras, tamaño del mapa de bits, tinta y su recuadro) se saca con el PDFium de la nube haciendo lo
mismo que app/mac/Visor/Motor.swift: FPDFBitmap_CreateEx en BGRA, relleno blanco, FPDF_RenderPageBitmap con FPDF_ANNOT y
«tinta» = píxeles con algún canal de color por debajo de 250. Hay que correrlo con el Python del entorno de
scripts/visor/pdfium_nube.sh, para que sea la misma versión de PDFium que la app; si no lo es, se para (exit 1).

Uso: /tmp/venv-pdfium/bin/python -I scripts/visor/casos_pdfium.py [--salida RUTA] [--ver CARPETA]
"""
import argparse
import base64
import ctypes
import datetime
import math
import os
import sys
import tempfile
from importlib import metadata

import pypdfium2 as pdfium
import pypdfium2.raw as pdfium_c

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ESCALAS = (1, 2)
LADO_MAXIMO = 4096          # MotorPDFium.ladoMaximo


def version_fijada():
    conf = {}
    with open(os.path.join(RAIZ, 'app', 'mac', 'pdfium.conf'), encoding='utf-8') as f:
        for linea in f:
            linea = linea.strip()
            if '=' in linea and not linea.startswith('#'):
                k, v = linea.split('=', 1)
                conf[k] = v.strip('"')
    return conf['PDFIUM_VERSION_LARGA']


def pdf_de_prueba():
    """Un PDF pequeño escrito a mano, con su tabla xref exacta."""
    contenido1 = b'BT /F1 24 Tf 20 120 Td (Mesa 0.16) Tj ET\n0 0 1 rg 200 30 60 40 re f\n'
    contenido2 = b'BT /F1 18 Tf 30 60 Td (PDFium) Tj ET\n'
    objetos = [
        b'<< /Type /Catalog /Pages 2 0 R >>',
        b'<< /Type /Pages /Kids [3 0 R 6 0 R] /Count 2 >>',
        b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 200] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
        b'<< /Length %d >>\nstream\n' % len(contenido1) + contenido1 + b'endstream',
        b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
        b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 200] /CropBox [10 20 290 180] /Rotate 90 '
        b'/Contents 7 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
        b'<< /Length %d >>\nstream\n' % len(contenido2) + contenido2 + b'endstream',
    ]
    salida = bytearray(b'%PDF-1.4\n')
    posiciones = []
    for i, o in enumerate(objetos, 1):
        posiciones.append(len(salida))
        salida += b'%d 0 obj\n' % i + o + b'\nendobj\n'
    xref = len(salida)
    salida += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objetos) + 1)
    for p in posiciones:
        salida += b'%010d 00000 n \n' % p
    salida += b'trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objetos) + 1, xref)
    return bytes(salida)


def redondear(x):
    """Como .rounded() de Swift (la mitad, hacia fuera del cero); round() de Python redondea al par."""
    return int(math.floor(x + 0.5)) if x >= 0 else -int(math.floor(-x + 0.5))


def dibujar(pagina, escala):
    """Lo mismo que MotorPDFium.dibujarYa: tamaño, mapa de bits BGRA, relleno blanco, FPDF_RenderPageBitmap y la tinta."""
    p = pagina.raw
    r = pdfium_c.FS_RECTF()
    pdfium_c.FPDF_GetPageBoundingBox(p, ctypes.byref(r))
    caja = (r.left, r.bottom, r.right - r.left, r.top - r.bottom)
    vueltas = pdfium_c.FPDFPage_GetRotation(p)
    giro = 0 if vueltas < 0 else vueltas * 90
    ancho_pt, alto_pt = pdfium_c.FPDF_GetPageWidthF(p), pdfium_c.FPDF_GetPageHeightF(p)
    tp = pdfium_c.FPDFText_LoadPage(p)
    letras = pdfium_c.FPDFText_CountChars(tp)
    pdfium_c.FPDFText_ClosePage(tp)
    mayor = max(ancho_pt, alto_pt) * escala
    reduce = LADO_MAXIMO / mayor if mayor > LADO_MAXIMO else 1
    ancho = max(1, redondear(ancho_pt * escala * reduce))
    alto = max(1, redondear(alto_pt * escala * reduce))
    fila = ancho * 4
    datos = (ctypes.c_uint8 * (fila * alto))()
    bmp = pdfium_c.FPDFBitmap_CreateEx(ancho, alto, pdfium_c.FPDFBitmap_BGRA, ctypes.cast(datos, ctypes.c_void_p), fila)
    pdfium_c.FPDFBitmap_FillRect(bmp, 0, 0, ancho, alto, 0xFFFFFFFF)
    pdfium_c.FPDF_RenderPageBitmap(bmp, p, 0, 0, ancho, alto, 0, pdfium_c.FPDF_ANNOT)
    pdfium_c.FPDFBitmap_Destroy(bmp)
    b = bytes(datos)
    n, x0, y0, x1, y1 = 0, ancho, alto, -1, -1
    for y in range(alto):
        base = y * fila
        for x in range(ancho):
            i = base + 4 * x
            if b[i] < 250 or b[i + 1] < 250 or b[i + 2] < 250:
                n += 1
                x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
    caja_tinta = (x0, y0, x1 - x0 + 1, y1 - y0 + 1) if n else None
    return dict(caja=caja, giro=giro, tamano=(ancho_pt, alto_pt), letras=letras, ancho=ancho, alto=alto,
                tinta=n / (ancho * alto), caja_tinta=caja_tinta, datos=b)


def numero(v):
    """Un número para Swift, sin ceros de más (300.0 → 300)."""
    v = round(float(v), 4)
    return str(int(v)) if v == int(v) else repr(v)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--salida', default=os.path.join(RAIZ, 'app', 'mac', 'Pruebas', 'CasosPDFium.swift'))
    ap.add_argument('--ver', help='carpeta donde dejar las páginas dibujadas en PNG, para mirarlas')
    a = ap.parse_args()

    if str(pdfium.PDFIUM_INFO) != version_fijada():
        sys.exit(f'Este PDFium es {pdfium.PDFIUM_INFO} y la app usa {version_fijada()} (app/mac/pdfium.conf): '
                 'corre el script con el Python de scripts/visor/pdfium_nube.sh.')

    datos_pdf = pdf_de_prueba()
    with tempfile.NamedTemporaryFile(suffix='.pdf', delete=False) as f:
        f.write(datos_pdf)
        ruta = f.name
    pdf = pdfium.PdfDocument(ruta)
    paginas = len(pdf)
    casos = []
    for k in range(1, paginas + 1):
        for e in ESCALAS:
            d = dibujar(pdf[k - 1], e)
            d.update(pagina=k, escala=e, paginas=paginas)
            casos.append(d)
            if a.ver:
                from PIL import Image
                os.makedirs(a.ver, exist_ok=True)
                Image.frombytes('RGBA', (d['ancho'], d['alto']), d['datos'], 'raw', 'BGRA').save(
                    os.path.join(a.ver, f'pagina{k}-x{e}.png'))
    # errores que también comprueban las pruebas
    no_existe = pdfium_c.FPDF_LoadDocument(b'/no/existe/tcee.pdf', None)
    codigo_no_existe = pdfium_c.FPDF_GetLastError() if not no_existe else 0
    pdf.close()
    os.unlink(ruta)
    if codigo_no_existe != 2:
        sys.exit(f'PDFium da {codigo_no_existe} al abrir un fichero que no existe; las pruebas esperan 2 (FPDF_ERR_FILE).')

    origen = f'PDFium {pdfium.PDFIUM_INFO}, pypdfium2 {metadata.version("pypdfium2")}, {datetime.date.today().isoformat()}'
    b64 = base64.b64encode(datos_pdf).decode('ascii')
    trozos = [b64[i:i + 100] for i in range(0, len(b64), 100)]
    lineas = [
        '// Generado por scripts/visor/casos_pdfium.py: no editar a mano (se rehace con ese script).',
        f'// Casos sacados de {origen}.',
        '// El PDF de prueba (dos páginas, escrito a mano) y lo que PDFium tiene que dar con él al dibujarlo como Motor.swift.',
        '// Los usa app/mac/Pruebas/PruebasPDFium.swift.',
        '',
        'import CoreGraphics',
        '',
        'private func rc(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat) -> CGRect {',
        '    CGRect(x: x, y: y, width: ancho, height: alto)',
        '}',
        'private func tm(_ ancho: CGFloat, _ alto: CGFloat) -> CGSize { CGSize(width: ancho, height: alto) }',
        '',
        f'let origenCasosPDFium = "{origen}"',
        '',
        '/// FPDF_GetLastError al abrir un fichero que no existe (FPDF_ERR_FILE).',
        f'let errorFicheroQueNoExiste = {codigo_no_existe}',
        '',
        'let pdfPruebaBase64 = ""',
    ]
    lineas += [f'    + "{t}"' for t in trozos]
    lineas += ['', 'let casosPDFium: [CasoPDFium] = [']
    for c in casos:
        ct = c['caja_tinta']
        lineas.append(
            f'    CasoPDFium(pagina: {c["pagina"]}, escala: {c["escala"]}, paginas: {c["paginas"]}, '
            f'caja: rc({", ".join(numero(v) for v in c["caja"])}), giro: {c["giro"]}, '
            f'tamano: tm({numero(c["tamano"][0])}, {numero(c["tamano"][1])}), letras: {c["letras"]}, '
            f'ancho: {c["ancho"]}, alto: {c["alto"]}, tinta: {c["tinta"]:.6f}, '
            f'cajaTinta: rc({", ".join(str(v) for v in ct)})),')
    lineas += [']', '']
    with open(a.salida, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lineas))
    print(f'{a.salida}: {len(casos)} casos ({origen})')
    for c in casos:
        print(f'  página {c["pagina"]} ×{c["escala"]}: caja {tuple(round(v, 2) for v in c["caja"])}, giro {c["giro"]}, '
              f'tamaño {tuple(round(v, 2) for v in c["tamano"])}, letras {c["letras"]}, {c["ancho"]}×{c["alto"]} px, '
              f'tinta {c["tinta"]:.4f}, recuadro {c["caja_tinta"]}')


if __name__ == '__main__':
    main()
