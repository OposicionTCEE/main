"""Memoria que retiene PDFium al leer un PDF, y lo que cuesta soltarla (main/VISOR.md §9, «Memoria»). Desde el 9/12/2026.

Uso (con el entorno de scripts/visor/pdfium_nube.sh, la misma versión de PDFium que la app):
    /tmp/venv-pdfium/bin/python -I scripts/visor/memoria_pdfium.py [--escala 2] fichero.pdf [...]

Para cada PDF, en un solo proceso y uno detrás de otro:
  1. Lo abre y lo lee entero: cada página se carga, se lee su texto, se dibuja a la escala dada en un mapa de bits que se
     destruye en el acto, y se suelta (texto y página). Ninguna página queda abierta.
  2. Lo vuelve a leer entero (lo que PDFium guardó del documento ya está dentro).
  3. Abre 50 páginas con su texto a la vez (lo que costaría guardarlas) y las suelta.
  4. Lo cierra, lo reabre y lo lee entero otra vez (lo guardado ya no está).
Mide el montón de malloc en uso (mallinfo2: lo que PDFium tiene reservado y no ha soltado) y el RSS del proceso, antes y
después de devolver al sistema lo soltado (malloc_trim): glibc no lo devuelve solo. En el Mac las cifras serán algo
distintas (otro asignador, otras fuentes de sustitución): sirven para comparar documentos y versiones de PDFium.
"""
import argparse
import ctypes
import os
import statistics
import sys
import time

import pypdfium2 as pdfium
import pypdfium2.raw as c

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
libc = ctypes.CDLL('libc.so.6')


class Mallinfo2(ctypes.Structure):
    _fields_ = [(n, ctypes.c_size_t) for n in (
        'arena', 'ordblks', 'smblks', 'hblks', 'hblkhd', 'usmblks', 'fsmblks', 'uordblks', 'fordblks', 'keepcost')]


libc.mallinfo2.restype = Mallinfo2
MB = 1048576


def version_fijada():
    conf = {}
    with open(os.path.join(RAIZ, 'app', 'mac', 'pdfium.conf'), encoding='utf-8') as f:
        for linea in f:
            linea = linea.strip()
            if '=' in linea and not linea.startswith('#'):
                k, v = linea.split('=', 1)
                conf[k] = v.strip('"')
    return conf['PDFIUM_VERSION_LARGA']


def monton():
    m = libc.mallinfo2()
    return m.uordblks + m.hblkhd


def rss():
    with open('/proc/self/statm') as f:
        return int(f.read().split()[1]) * os.sysconf('SC_PAGE_SIZE')


def abrir(ruta):
    doc = c.FPDF_LoadDocument(ruta.encode(), None)
    if not doc:
        sys.exit(f'No abre {ruta}: error {c.FPDF_GetLastError()}')
    return doc


def leer_pagina(doc, i, escala):
    """Cargar, texto, dibujar y soltar una página; devuelve lo que tardó en ms."""
    t0 = time.perf_counter()
    pagina = c.FPDF_LoadPage(doc, i)
    texto = c.FPDFText_LoadPage(pagina)
    c.FPDFText_CountChars(texto)
    ancho = int(c.FPDF_GetPageWidthF(pagina) * escala)
    alto = int(c.FPDF_GetPageHeightF(pagina) * escala)
    mapa = c.FPDFBitmap_Create(ancho, alto, 0)
    c.FPDFBitmap_FillRect(mapa, 0, 0, ancho, alto, 0xFFFFFFFF)
    c.FPDF_RenderPageBitmap(mapa, pagina, 0, 0, ancho, alto, 0, c.FPDF_ANNOT | c.FPDF_LCD_TEXT)
    c.FPDFBitmap_Destroy(mapa)
    c.FPDFText_ClosePage(texto)
    c.FPDF_ClosePage(pagina)
    return (time.perf_counter() - t0) * 1000


def resumen(tiempos):
    t = sorted(tiempos)
    p90 = t[max(0, int(len(t) * 0.9) - 1)]
    return statistics.median(t), p90


def medir(ruta, escala):
    nombre = os.path.basename(ruta)
    libc.malloc_trim(0)
    base = monton()
    t0 = time.perf_counter()
    doc = abrir(ruta)
    paginas = c.FPDF_GetPageCount(doc)
    t_abrir = (time.perf_counter() - t0) * 1000
    curva, t1 = [], []
    for i in range(paginas):
        t1.append(leer_pagina(doc, i, escala))
        if (i + 1) % 25 == 0 or i + 1 == paginas:
            curva.append(f'{i + 1}:{(monton() - base) / MB:.0f}')
    retenido = (monton() - base) / MB
    t2 = [leer_pagina(doc, i, escala) for i in range(paginas)]
    antes = monton()
    abiertas = []
    for i in range(min(50, paginas)):
        pagina = c.FPDF_LoadPage(doc, i)
        abiertas.append((pagina, c.FPDFText_LoadPage(pagina)))
    con_texto = (monton() - antes) / MB
    for pagina, texto in abiertas:
        c.FPDFText_ClosePage(texto)
        c.FPDF_ClosePage(pagina)
    rss_abierto = rss() / MB
    c.FPDF_CloseDocument(doc)
    tras_cerrar = (monton() - base) / MB
    rss_cerrado = rss() / MB
    libc.malloc_trim(0)
    rss_devuelto = rss() / MB
    t0 = time.perf_counter()
    doc = abrir(ruta)
    c.FPDF_GetPageCount(doc)
    t_reabrir = (time.perf_counter() - t0) * 1000
    t3 = [leer_pagina(doc, i, escala) for i in range(paginas)]
    c.FPDF_CloseDocument(doc)
    libc.malloc_trim(0)
    m1, p1 = resumen(t1)
    m2, _ = resumen(t2)
    m3, _ = resumen(t3)
    print(f'== {nombre} ({os.path.getsize(ruta) / MB:.1f} MB, {paginas} págs.; abrir {t_abrir:.0f} ms)')
    print(f'  retenido por PDFium con todas las páginas soltadas (páginas leídas:MB): {"  ".join(curva)}')
    print(f'  por página (cargar + texto + dibujar ×{escala:g} + soltar): 1.ª lectura mediana {m1:.0f} ms (p90 {p1:.0f});'
          f' con lo retenido {m2:.0f} ms; tras reabrir ({t_reabrir:.0f} ms) {m3:.0f} ms')
    print(f'  {min(50, paginas)} páginas abiertas con su texto: +{con_texto:.1f} MB')
    print(f'  al cerrar: retenido {tras_cerrar:.1f} MB; RSS {rss_abierto:.0f} MB abierto, {rss_cerrado:.0f} MB cerrado,'
          f' {rss_devuelto:.0f} MB tras devolverlo al sistema')
    return (nombre, paginas, retenido, retenido / max(1, paginas), m1, p1, m2, t_reabrir)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--escala', type=float, default=2.0)
    ap.add_argument('pdf', nargs='+')
    args = ap.parse_args()
    if str(pdfium.PDFIUM_INFO) != version_fijada():
        sys.exit(f'Este PDFium es {pdfium.PDFIUM_INFO} y la app usa {version_fijada()} (app/mac/pdfium.conf): '
                 'usa el entorno de scripts/visor/pdfium_nube.sh.')
    print(f'PDFium {pdfium.PDFIUM_INFO}; escala ×{args.escala:g}')
    filas = [medir(ruta, args.escala) for ruta in args.pdf]
    print()
    print('| Documento | Páginas | Retenido tras leerlo entero | Por página | Página: 1.ª lectura (p90) | Con lo retenido | Reabrir |')
    print('| --- | --- | --- | --- | --- | --- | --- |')
    for nombre, paginas, retenido, por, m1, p1, m2, t_re in filas:
        print(f'| {nombre} | {paginas} | {retenido:.0f} MB | {por:.1f} MB | {m1:.0f} ms ({p1:.0f}) | {m2:.0f} ms |'
              f' {t_re:.0f} ms |')


if __name__ == '__main__':
    main()
