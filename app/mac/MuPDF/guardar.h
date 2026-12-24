/*
 * guardar.h — guardar las marcas de la Mesa en un PDF con MuPDF en C (0.57, F6; main/VISOR.md §10b).
 *
 * Hace lo mismo que scripts/mesa_guardar.py con PyMuPDF 1.26.5 (MuPDF 1.26.10): el mismo encargo JSON, la misma respuesta
 * JSON y el mismo PDF, porque llama a las mismas funciones de MuPDF en el mismo orden que PyMuPDF. Lo que no sabe hacer igual
 * (anotaciones de otros programas que hay que redibujar, encargos raros, cualquier fallo antes de guardar) no lo toca: contesta
 * {"ok": false, "codigo": "usar-python", "error": "…"} sin haber escrito nada en el PDF, y quien lo llama lo repite con Python.
 *
 * Desde la 0.61, también lo escrito a mano (tipo "trazo", una anotación Ink; los datos, en mesa_guardar.py). Si sus trazos
 * están mal (sin puntos, más de 10 000, un punto que no son dos números, un grosor o una opacidad raros), contesta
 * {"ok": false, "codigo": "trazo", "error": "…"} sin tocar el PDF, y nunca «usar-python» por ellos.
 *
 * En el Mac lo usa la herramienta tcee-guardar (principal.c), que fabrica scripts/instalar_app.sh; desde la 0.58, el iPad lo
 * enlaza dentro de la app con el mapa de módulo de esta carpeta.
 */
#ifndef TCEE_GUARDAR_H
#define TCEE_GUARDAR_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* El encargo (`largo` bytes de JSON en UTF-8, como el fichero que recibe mesa_guardar.py) y su respuesta: una línea JSON,
   sin el salto final, en memoria que hay que soltar con free(). Nunca devuelve NULL salvo si no hay memoria. */
char *tcee_guardar(const char *encargo, size_t largo);

/* La versión de MuPDF con la que se compiló (FZ_VERSION), para el registro */
const char *tcee_guardar_version_mupdf(void);

#ifdef __cplusplus
}
#endif

#endif
