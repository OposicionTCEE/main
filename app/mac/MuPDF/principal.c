/*
 * principal.c — la herramienta tcee-guardar (0.57, F6; main/VISOR.md §10b): lo mismo que scripts/mesa_guardar.py, con el
 * mismo uso (tcee-guardar <encargo.json>) y la misma respuesta (una línea JSON por la salida estándar, siempre con código de
 * salida 0). La fabrica y la prueba scripts/instalar_app.sh, con el MuPDF de PyMuPDF (app/mac/mupdf.conf); la lanza la app
 * (TCEE.swift, MesaMac.ejecutarGuardado) en vez de Python si el instalador la aprobó, y si contesta «usar-python», lanza
 * Python.
 */
#include "guardar.h"

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static void decir(const char *linea)
{
	fputs(linea, stdout);
	fputc('\n', stdout);
	fflush(stdout);
}

int main(int argc, char **argv)
{
	if (argc == 2 && strcmp(argv[1], "--version") == 0)
	{
		printf("tcee-guardar con MuPDF %s\n", tcee_guardar_version_mupdf());
		return 0;
	}
	if (argc != 2)
	{
		decir("{\"ok\": false, \"codigo\": \"uso\", \"error\": \"Uso: tcee-guardar <encargo.json>\"}");
		return 0;
	}
	FILE *f = fopen(argv[1], "rb");
	char *datos = NULL;
	size_t n = 0, cap = 0;
	int fallo = f ? 0 : errno;
	while (f && !fallo)
	{
		if (n == cap)
		{
			size_t nuevo = cap ? cap * 2 : 65536;
			char *d = realloc(datos, nuevo);
			if (!d) { fallo = ENOMEM; break; }
			datos = d;
			cap = nuevo;
		}
		size_t leido = fread(datos + n, 1, cap - n, f);
		n += leido;
		if (leido == 0) { if (ferror(f)) fallo = EIO; break; }
	}
	if (f) fclose(f);
	if (fallo)
	{
		char buf[300];
		snprintf(buf, sizeof buf, "{\"ok\": false, \"codigo\": \"encargo\", \"error\": \"No se puede leer el encargo: %s\"}",
		         strerror(fallo));
		decir(buf);
		free(datos);
		return 0;
	}
	char *r = tcee_guardar(datos ? datos : "", n);
	free(datos);
	decir(r ? r : "{\"ok\": false, \"codigo\": \"usar-python\", \"error\": \"Sin memoria.\"}");
	free(r);
	return 0;
}
