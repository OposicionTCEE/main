/*
 * guardar.c — guardar las marcas de la Mesa en un PDF con MuPDF en C (0.57, F6; main/VISOR.md §10b). Ver guardar.h.
 *
 * La regla es una sola: el mismo PDF que scripts/mesa_guardar.py con PyMuPDF 1.26.5 (MuPDF 1.26.10). Por eso cada paso copia
 * las llamadas a MuPDF que hace PyMuPDF, en su orden y con sus rarezas (el nombre de la marca se pone imprimiendo el objeto y
 * leyéndolo otra vez, como Document.xref_set_key; la medida del texto se salta un carácter tras cada letra de varios bytes, como
 * get_text_length; el /DA del cuadro de texto lleva el tamaño como lo escribe Python, «12.0»). Los nombres de las funciones de
 * PyMuPDF van en los comentarios, para cotejarlas. Lo que PyMuPDF haría de otra forma que aquí no se copia (redibujar marcas de
 * otros programas, encargos con datos raros) o cualquier fallo de MuPDF antes de guardar acaban en «usar-python» sin escribir
 * nada: la app lo repite entonces con mesa_guardar.py, que da el resultado de siempre.
 *
 * Desde la 0.61, el séptimo tipo, «trazo» (lo escrito a mano con el Apple Pencil, una anotación Ink): Page.add_ink_annot y
 * después set_border, set_colors y set_opacity, como Pdf.trazo. Sus datos propios («trazos», «grosor», «opacidad») se revisan
 * antes que nada con la misma regla en los dos (revisar_trazos) y, si están mal, se contesta «trazo» sin tocar el PDF: nunca
 * van a Python, que el iPad no tiene.
 */
#include "guardar.h"

#include <mupdf/fitz.h>
#include <mupdf/pdf.h>

#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

/* ------------------------------------------------------------------------------------------------------------------------
 * Memoria: un montón que se suelta entero al acabar (el iPad lo llamará dentro de la app: nada se queda reservado)
 * ------------------------------------------------------------------------------------------------------------------------ */

typedef struct bloque { struct bloque *sig; size_t usado, cap; } bloque;
typedef struct { bloque *primero; int sin_memoria; } monton;

static void *reservar(monton *m, size_t n)
{
	bloque *b = m->primero;
	n = (n + 15) & ~(size_t)15;
	if (!b || b->cap - b->usado < n)
	{
		size_t cap = n > 65536 ? n : 65536;
		bloque *nuevo = malloc(sizeof(bloque) + 16 + cap);
		if (!nuevo) { m->sin_memoria = 1; return NULL; }
		nuevo->sig = m->primero;
		nuevo->usado = 0;
		nuevo->cap = cap;
		m->primero = nuevo;
		b = nuevo;
	}
	char *base = (char *)(b + 1);
	base += (16 - ((uintptr_t)base & 15)) & 15;
	void *p = base + b->usado;
	b->usado += n;
	memset(p, 0, n);
	return p;
}

static void soltar_monton(monton *m)
{
	bloque *b = m->primero;
	while (b) { bloque *s = b->sig; free(b); b = s; }
	m->primero = NULL;
}

/* Texto que crece (con malloc: lo que se devuelve al final sale de aquí) */
typedef struct { char *s; size_t n, cap; int sin_memoria; } cadena;

static void c_bytes(cadena *c, const char *s, size_t n)
{
	if (c->sin_memoria) return;
	if (c->n + n + 1 > c->cap)
	{
		size_t cap = c->cap ? c->cap : 256;
		while (cap < c->n + n + 1) cap *= 2;
		char *nuevo = realloc(c->s, cap);
		if (!nuevo) { c->sin_memoria = 1; return; }
		c->s = nuevo;
		c->cap = cap;
	}
	if (n) memcpy(c->s + c->n, s, n);
	c->n += n;
	c->s[c->n] = 0;
}
static void c_texto(cadena *c, const char *s) { c_bytes(c, s, strlen(s)); }
static void c_byte(cadena *c, char b) { c_bytes(c, &b, 1); }
static void c_printf(cadena *c, const char *fmt, ...)
{
	char buf[512];
	va_list ap;
	va_start(ap, fmt);
	int n = vsnprintf(buf, sizeof buf, fmt, ap);
	va_end(ap);
	if (n < 0) return;
	if ((size_t)n < sizeof buf) { c_bytes(c, buf, (size_t)n); return; }
	char *grande = malloc((size_t)n + 1);
	if (!grande) { c->sin_memoria = 1; return; }
	va_start(ap, fmt);
	vsnprintf(grande, (size_t)n + 1, fmt, ap);
	va_end(ap);
	c_bytes(c, grande, (size_t)n);
	free(grande);
}

/* ------------------------------------------------------------------------------------------------------------------------
 * UTF-8 y las cadenas de Python
 * ------------------------------------------------------------------------------------------------------------------------ */

/* Si `s` es UTF-8 válido como lo pide Python al leer el encargo (sin formas largas, sin sustitutos, hasta U+10FFFF) */
static int utf8_valido(const unsigned char *s, size_t n)
{
	size_t i = 0;
	while (i < n)
	{
		unsigned c = s[i];
		if (c < 0x80) { i++; continue; }
		size_t k;
		unsigned cp, minimo;
		if (c >= 0xC2 && c <= 0xDF) { k = 1; cp = c & 0x1F; minimo = 0x80; }
		else if (c >= 0xE0 && c <= 0xEF) { k = 2; cp = c & 0x0F; minimo = 0x800; }
		else if (c >= 0xF0 && c <= 0xF4) { k = 3; cp = c & 0x07; minimo = 0x10000; }
		else return 0;
		if (k >= n - i) return 0;
		for (size_t j = 1; j <= k; j++)
		{
			unsigned d = s[i + j];
			if ((d & 0xC0) != 0x80) return 0;
			cp = (cp << 6) | (d & 0x3F);
		}
		if (cp < minimo || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) return 0;
		i += k + 1;
	}
	return 1;
}

/* El siguiente carácter de un UTF-8 ya comprobado (o de los que produce MuPDF) */
static size_t utf8_siguiente(const unsigned char *s, size_t n, int *cp)
{
	if (n == 0) { *cp = 0; return 0; }
	unsigned c = s[0];
	if (c < 0x80 || n < 2) { *cp = (int)c; return 1; }
	if ((c & 0xE0) == 0xC0) { *cp = (int)(((c & 0x1F) << 6) | (s[1] & 0x3F)); return 2; }
	if ((c & 0xF0) == 0xE0 && n >= 3) { *cp = (int)(((c & 0x0F) << 12) | ((s[1] & 0x3F) << 6) | (s[2] & 0x3F)); return 3; }
	if ((c & 0xF8) == 0xF0 && n >= 4)
	{
		*cp = (int)(((c & 0x07) << 18) | ((s[1] & 0x3F) << 12) | ((s[2] & 0x3F) << 6) | (s[3] & 0x3F));
		return 4;
	}
	*cp = (int)c;
	return 1;
}

static int utf8_largo(int cp) { return cp < 0x80 ? 1 : cp < 0x800 ? 2 : cp < 0x10000 ? 3 : 4; }

static void utf8_poner(cadena *c, int cp)
{
	char b[4];
	if (cp < 0x80) { b[0] = (char)cp; c_bytes(c, b, 1); }
	else if (cp < 0x800) { b[0] = (char)(0xC0 | (cp >> 6)); b[1] = (char)(0x80 | (cp & 0x3F)); c_bytes(c, b, 2); }
	else if (cp < 0x10000)
	{
		b[0] = (char)(0xE0 | (cp >> 12)); b[1] = (char)(0x80 | ((cp >> 6) & 0x3F)); b[2] = (char)(0x80 | (cp & 0x3F));
		c_bytes(c, b, 3);
	}
	else
	{
		b[0] = (char)(0xF0 | (cp >> 18)); b[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
		b[2] = (char)(0x80 | ((cp >> 6) & 0x3F)); b[3] = (char)(0x80 | (cp & 0x3F));
		c_bytes(c, b, 4);
	}
}

/* str.isspace() de Python (lo que quita str.strip() y separa str.split()) */
static int espacio_py(int c)
{
	return (c >= 0x09 && c <= 0x0D) || (c >= 0x1C && c <= 0x20) || c == 0x85 || c == 0xA0 || c == 0x1680 ||
		(c >= 0x2000 && c <= 0x200A) || c == 0x2028 || c == 0x2029 || c == 0x202F || c == 0x205F || c == 0x3000;
}

/* str.strip(): [*ini, *ini + *largo) sin los espacios de Python de los dos lados */
static void quitar_espacios(const char *s, size_t n, size_t *ini, size_t *largo)
{
	const unsigned char *u = (const unsigned char *)s;
	size_t a = 0, b = n;
	while (a < b)
	{
		int cp;
		size_t k = utf8_siguiente(u + a, b - a, &cp);
		if (!espacio_py(cp)) break;
		a += k;
	}
	while (b > a)
	{
		size_t p = b - 1;
		while (p > a && (u[p] & 0xC0) == 0x80) p--;
		int cp;
		utf8_siguiente(u + p, b - p, &cp);
		if (!espacio_py(cp)) break;
		b = p;
	}
	*ini = a;
	*largo = b - a;
}

/* repr() de un float de Python, que es como lo escribe str() en el /DA («12.0», «10.5») */
static void repr_float(double v, char *out, size_t tam)
{
	if (v != v) { snprintf(out, tam, "nan"); return; }
	if (isinf(v)) { snprintf(out, tam, v < 0 ? "-inf" : "inf"); return; }
	if (v == 0) { snprintf(out, tam, signbit(v) ? "-0.0" : "0.0"); return; }
	char buf[64];
	int p;
	for (p = 0; p <= 16; p++)
	{
		snprintf(buf, sizeof buf, "%.*e", p, v);
		if (strtod(buf, NULL) == v) break;
	}
	const char *q = buf;
	int negativo = 0;
	if (*q == '-') { negativo = 1; q++; }
	char cifras[32];
	int nc = 0;
	while (*q && *q != 'e')
	{
		if (*q >= '0' && *q <= '9' && nc < 31) cifras[nc++] = *q;
		q++;
	}
	cifras[nc] = 0;
	int exp10 = (*q == 'e') ? atoi(q + 1) : 0;
	while (nc > 1 && cifras[nc - 1] == '0') cifras[--nc] = 0;
	char res[96];
	int r = 0;
	if (negativo) res[r++] = '-';
	if (exp10 >= -4 && exp10 < 16)
	{
		if (exp10 >= 0)
		{
			for (int i = 0; i <= exp10; i++) res[r++] = i < nc ? cifras[i] : '0';
			res[r++] = '.';
			if (nc > exp10 + 1) for (int i = exp10 + 1; i < nc; i++) res[r++] = cifras[i];
			else res[r++] = '0';
		}
		else
		{
			res[r++] = '0';
			res[r++] = '.';
			for (int i = 0; i < -exp10 - 1; i++) res[r++] = '0';
			for (int i = 0; i < nc; i++) res[r++] = cifras[i];
		}
		res[r] = 0;
	}
	else
	{
		res[r++] = cifras[0];
		if (nc > 1) { res[r++] = '.'; for (int i = 1; i < nc; i++) res[r++] = cifras[i]; }
		res[r] = 0;
		snprintf(res + r, sizeof res - (size_t)r, "e%c%02d", exp10 < 0 ? '-' : '+', exp10 < 0 ? -exp10 : exp10);
	}
	snprintf(out, tam, "%s", res);
}

/* float() de Python con un número escrito a la manera del PDF: 1 si lo lee, 0 si Python fallaría con ValueError, -1 si
   Python lo leería de otra forma que aquí no se copia (inf, nan, guiones bajos, cifras de otras escrituras) */
static int float_py(const char *s, size_t n, double *v)
{
	char buf[128];
	if (n == 0) return 0;
	if (n >= sizeof buf) return -1;
	size_t i = 0;
	if (s[i] == '+' || s[i] == '-') i++;
	size_t ent = 0, frac = 0;
	while (i < n && s[i] >= '0' && s[i] <= '9') { i++; ent++; }
	if (i < n && s[i] == '.') { i++; while (i < n && s[i] >= '0' && s[i] <= '9') { i++; frac++; } }
	int bien = (ent + frac) > 0;
	if (bien && i < n && (s[i] == 'e' || s[i] == 'E'))
	{
		size_t j = i + 1, ex = 0;
		if (j < n && (s[j] == '+' || s[j] == '-')) j++;
		while (j < n && s[j] >= '0' && s[j] <= '9') { j++; ex++; }
		if (ex) i = j; else bien = 0;
	}
	if (bien && i == n)
	{
		memcpy(buf, s, n);
		buf[n] = 0;
		*v = strtod(buf, NULL);
		return 1;
	}
	for (size_t k = 0; k < n; k++)
	{
		unsigned char c = (unsigned char)s[k];
		if (c >= 0x80 || c == '_' || c == 'i' || c == 'I' || c == 'n' || c == 'N') return -1;
	}
	return 0;
}

/* ------------------------------------------------------------------------------------------------------------------------
 * JSON, como json.load de Python (lo que él rechaza es «encargo»; lo que acepta de otra forma, «usar-python»)
 * ------------------------------------------------------------------------------------------------------------------------ */

typedef enum { JN_NULO, JN_BOOL, JN_NUMERO, JN_TEXTO, JN_LISTA, JN_OBJETO } nodo_tipo;

typedef struct nodo nodo;
struct nodo {
	nodo_tipo tipo;
	int verdad;              /* JN_BOOL */
	double numero;           /* JN_NUMERO */
	int entero;              /* escrito sin punto ni exponente: en Python, un int */
	int raro;                /* un int que en Python no cabe en un float (float() fallaría con OverflowError) */
	char *texto;             /* JN_TEXTO, en UTF-8 */
	size_t largo;
	int sustituto;           /* con un sustituto UTF-16 suelto o un \u0000: Python no lo pasaría igual a MuPDF */
	size_t n;                /* JN_LISTA, JN_OBJETO */
	nodo **hijos;
	nodo **claves;
};

typedef struct {
	const unsigned char *s;
	size_t n, i;
	int fallo;
	char mensaje[160];
	int hondo;
	monton *m;
} lector;

static void j_fallo(lector *l, const char *que)
{
	if (!l->fallo) { l->fallo = 1; snprintf(l->mensaje, sizeof l->mensaje, "%s (byte %zu)", que, l->i); }
}

static void j_blancos(lector *l)
{
	while (l->i < l->n && (l->s[l->i] == ' ' || l->s[l->i] == '\t' || l->s[l->i] == '\n' || l->s[l->i] == '\r')) l->i++;
}

static nodo *j_nuevo(lector *l, nodo_tipo t)
{
	nodo *v = reservar(l->m, sizeof(nodo));
	if (!v) { j_fallo(l, "sin memoria"); return NULL; }
	v->tipo = t;
	return v;
}

static int j_hex4(lector *l, unsigned *v)
{
	if (l->i + 4 > l->n) return 0;
	unsigned r = 0;
	for (int k = 0; k < 4; k++)
	{
		unsigned char c = l->s[l->i + k];
		r <<= 4;
		if (c >= '0' && c <= '9') r |= c - '0';
		else if (c >= 'a' && c <= 'f') r |= c - 'a' + 10;
		else if (c >= 'A' && c <= 'F') r |= c - 'A' + 10;
		else return 0;
	}
	l->i += 4;
	*v = r;
	return 1;
}

static nodo *j_texto(lector *l)
{
	nodo *v = j_nuevo(l, JN_TEXTO);
	if (!v) return NULL;
	cadena c = { 0 };
	l->i++;   /* la comilla */
	for (;;)
	{
		if (l->i >= l->n) { j_fallo(l, "texto sin cerrar"); break; }
		unsigned char ch = l->s[l->i];
		if (ch == '"') { l->i++; break; }
		if (ch < 0x20) { j_fallo(l, "carácter de control en un texto"); break; }
		if (ch != '\\') { c_byte(&c, (char)ch); l->i++; continue; }
		l->i++;
		if (l->i >= l->n) { j_fallo(l, "texto sin cerrar"); break; }
		ch = l->s[l->i++];
		if (ch == '"') c_byte(&c, '"');
		else if (ch == '\\') c_byte(&c, '\\');
		else if (ch == '/') c_byte(&c, '/');
		else if (ch == 'b') c_byte(&c, '\b');
		else if (ch == 'f') c_byte(&c, '\f');
		else if (ch == 'n') c_byte(&c, '\n');
		else if (ch == 'r') c_byte(&c, '\r');
		else if (ch == 't') c_byte(&c, '\t');
		else if (ch == 'u')
		{
			unsigned u;
			if (!j_hex4(l, &u)) { j_fallo(l, "\\u mal escrito"); break; }
			int hecho = 0;
			if (u >= 0xD800 && u <= 0xDBFF && l->i + 6 <= l->n && l->s[l->i] == '\\' && l->s[l->i + 1] == 'u')
			{
				size_t antes = l->i;
				unsigned u2;
				l->i += 2;
				if (j_hex4(l, &u2) && u2 >= 0xDC00 && u2 <= 0xDFFF)
				{
					utf8_poner(&c, (int)(0x10000 + ((u - 0xD800) << 10) + (u2 - 0xDC00)));
					hecho = 1;
				}
				else l->i = antes;
			}
			if (!hecho)
			{
				if ((u >= 0xD800 && u <= 0xDFFF) || u == 0) { v->sustituto = 1; utf8_poner(&c, 0xFFFD); }
				else utf8_poner(&c, (int)u);
			}
		}
		else { j_fallo(l, "escape desconocido"); break; }
	}
	if (c.sin_memoria) j_fallo(l, "sin memoria");
	v->largo = c.n;
	v->texto = reservar(l->m, c.n + 1);
	if (v->texto && c.n) memcpy(v->texto, c.s, c.n);
	free(c.s);
	return v;
}

static nodo *j_numero(lector *l)
{
	size_t ini = l->i;
	int entero = 1;
	if (l->i < l->n && l->s[l->i] == '-') l->i++;
	if (l->i + 8 <= l->n && memcmp(l->s + l->i, "Infinity", 8) == 0)
	{
		l->i += 8;
		nodo *v = j_nuevo(l, JN_NUMERO);
		if (v) v->numero = l->s[ini] == '-' ? -INFINITY : INFINITY;
		return v;
	}
	if (l->i >= l->n || l->s[l->i] < '0' || l->s[l->i] > '9') { j_fallo(l, "número mal escrito"); return NULL; }
	if (l->s[l->i] == '0') l->i++;
	else while (l->i < l->n && l->s[l->i] >= '0' && l->s[l->i] <= '9') l->i++;
	if (l->i + 1 < l->n && l->s[l->i] == '.' && l->s[l->i + 1] >= '0' && l->s[l->i + 1] <= '9')
	{
		entero = 0;
		l->i++;
		while (l->i < l->n && l->s[l->i] >= '0' && l->s[l->i] <= '9') l->i++;
	}
	if (l->i < l->n && (l->s[l->i] == 'e' || l->s[l->i] == 'E'))
	{
		size_t j = l->i + 1;
		if (j < l->n && (l->s[j] == '+' || l->s[j] == '-')) j++;
		if (j < l->n && l->s[j] >= '0' && l->s[j] <= '9')
		{
			entero = 0;
			while (j < l->n && l->s[j] >= '0' && l->s[j] <= '9') j++;
			l->i = j;
		}
	}
	size_t largo = l->i - ini;
	char *buf = reservar(l->m, largo + 1);
	nodo *v = j_nuevo(l, JN_NUMERO);
	if (!buf || !v) return NULL;
	memcpy(buf, l->s + ini, largo);
	v->numero = strtod(buf, NULL);
	v->entero = entero;
	if (entero && isinf(v->numero)) v->raro = 1;
	return v;
}

static nodo *j_valor(lector *l);

static nodo *j_lista(lector *l, int objeto)
{
	nodo *v = j_nuevo(l, objeto ? JN_OBJETO : JN_LISTA);
	if (!v) return NULL;
	size_t cap = 8;
	v->hijos = reservar(l->m, cap * sizeof(nodo *));
	if (objeto) v->claves = reservar(l->m, cap * sizeof(nodo *));
	if (!v->hijos || (objeto && !v->claves)) { j_fallo(l, "sin memoria"); return v; }
	l->i++;
	if (++l->hondo > 400) { j_fallo(l, "demasiado hondo"); return v; }
	j_blancos(l);
	if (l->i < l->n && l->s[l->i] == (objeto ? '}' : ']')) { l->i++; l->hondo--; return v; }
	for (;;)
	{
		nodo *clave = NULL;
		if (objeto)
		{
			j_blancos(l);
			if (l->i >= l->n || l->s[l->i] != '"') { j_fallo(l, "falta el nombre de una clave"); return v; }
			clave = j_texto(l);
			if (l->fallo) return v;
			j_blancos(l);
			if (l->i >= l->n || l->s[l->i] != ':') { j_fallo(l, "faltan los dos puntos"); return v; }
			l->i++;
		}
		nodo *hijo = j_valor(l);
		if (l->fallo) return v;
		if (v->n == cap)
		{
			nodo **h = reservar(l->m, cap * 2 * sizeof(nodo *));
			if (!h) { j_fallo(l, "sin memoria"); return v; }
			memcpy(h, v->hijos, cap * sizeof(nodo *));
			v->hijos = h;
			if (objeto)
			{
				nodo **k = reservar(l->m, cap * 2 * sizeof(nodo *));
				if (!k) { j_fallo(l, "sin memoria"); return v; }
				memcpy(k, v->claves, cap * sizeof(nodo *));
				v->claves = k;
			}
			cap *= 2;
		}
		if (objeto) v->claves[v->n] = clave;
		v->hijos[v->n++] = hijo;
		j_blancos(l);
		if (l->i < l->n && l->s[l->i] == ',') { l->i++; continue; }
		if (l->i < l->n && l->s[l->i] == (objeto ? '}' : ']')) { l->i++; break; }
		j_fallo(l, objeto ? "falta una coma o la llave de cierre" : "falta una coma o el corchete de cierre");
		return v;
	}
	l->hondo--;
	return v;
}

static nodo *j_valor(lector *l)
{
	j_blancos(l);
	if (l->i >= l->n) { j_fallo(l, "falta un valor"); return NULL; }
	unsigned char c = l->s[l->i];
	if (c == '{') return j_lista(l, 1);
	if (c == '[') return j_lista(l, 0);
	if (c == '"') return j_texto(l);
	if (c == '-' || (c >= '0' && c <= '9')) return j_numero(l);
	if (l->i + 4 <= l->n && memcmp(l->s + l->i, "null", 4) == 0) { l->i += 4; return j_nuevo(l, JN_NULO); }
	if (l->i + 4 <= l->n && memcmp(l->s + l->i, "true", 4) == 0)
	{
		l->i += 4;
		nodo *v = j_nuevo(l, JN_BOOL);
		if (v) v->verdad = 1;
		return v;
	}
	if (l->i + 5 <= l->n && memcmp(l->s + l->i, "false", 5) == 0) { l->i += 5; return j_nuevo(l, JN_BOOL); }
	if (l->i + 3 <= l->n && memcmp(l->s + l->i, "NaN", 3) == 0)
	{
		l->i += 3;
		nodo *v = j_nuevo(l, JN_NUMERO);
		if (v) v->numero = NAN;
		return v;
	}
	if (l->i + 8 <= l->n && memcmp(l->s + l->i, "Infinity", 8) == 0) return j_numero(l);
	j_fallo(l, "falta un valor");
	return NULL;
}

/* dict.get(clave) de Python: con claves repetidas, vale la última */
static nodo *j_clave(nodo *o, const char *clave)
{
	if (!o || o->tipo != JN_OBJETO) return NULL;
	size_t n = strlen(clave);
	for (size_t k = o->n; k-- > 0;)
		if (o->claves[k]->largo == n && memcmp(o->claves[k]->texto, clave, n) == 0) return o->hijos[k];
	return NULL;
}

/* La verdad de Python de un valor (para «x or y») */
static int j_verdad(nodo *v)
{
	if (!v) return 0;
	switch (v->tipo)
	{
	case JN_NULO: return 0;
	case JN_BOOL: return v->verdad;
	case JN_NUMERO: return v->numero != 0 || v->numero != v->numero;
	case JN_TEXTO: return v->largo > 0;
	default: return v->n > 0;
	}
}

/* ------------------------------------------------------------------------------------------------------------------------
 * El encargo, comprobado antes de abrir el PDF (como lo leería mesa_guardar.py)
 * ------------------------------------------------------------------------------------------------------------------------ */

typedef struct { int hay; double v; } quizas;       /* numero(): None o un float */

typedef struct {
	quizas pagina, x, y, ancho, alto;
} linea;

typedef struct {
	const char *id; size_t id_n;                 /* str(marca.get("id") or "").strip() */
	const char *tipo; size_t tipo_n;             /* marca.get("tipo") or "resaltado"; «encargo» vale como mensaje */
	const char *comentario; size_t comentario_n;
	const char *texto; size_t texto_n;
	nodo *color;                                   /* tal cual (color() lo lee al usarlo) */
	quizas tamano;
	linea *lineas;
	size_t n_lineas;
	nodo *trazos;                                  /* tipo trazo (0.61): la lista de trazos, ya revisada (revisar_trazos) */
	double grosor, opacidad;                       /* tipo trazo: los del encargo o, si faltan, GROSOR y 1 */
} marca;

typedef struct {
	const char *pdf; size_t pdf_n;
	const char **quitar; size_t *quitar_n; size_t n_quitar;
	marca *poner; size_t n_poner;
} encargo;

/* numero(x) de mesa_guardar.py: float(x) si es un número de verdad y |x| < 1e6. Un texto o un booleano los leería Python de
   otra forma (float("12"), float(True)): esos van a Python */
static int j_numero_py(nodo *v, quizas *q, const char **motivo)
{
	q->hay = 0;
	if (!v || v->tipo == JN_NULO || v->tipo == JN_LISTA || v->tipo == JN_OBJETO) return 1;
	if (v->tipo != JN_NUMERO || v->raro) { *motivo = "un número que no es un número"; return 0; }
	double x = v->numero;
	if (x == x && fabs(x) < 1e6) { q->hay = 1; q->v = x; }
	return 1;
}

/* str(x or "") de mesa_guardar.py, solo para textos (otro valor «verdadero» va a Python: str() lo escribiría a su manera) */
static int j_texto_py(nodo *v, const char **s, size_t *n, const char **motivo)
{
	*s = "";
	*n = 0;
	if (!j_verdad(v)) return 1;
	if (v->tipo != JN_TEXTO || v->sustituto) { *motivo = "un dato que no es un texto"; return 0; }
	*s = v->texto;
	*n = v->largo;
	return 1;
}

/* Lo escrito a mano (0.61): como mucho, TRAZO_PUNTOS puntos por marca; el grosor, en puntos del PDF; lo mismo en
   mesa_guardar.py */
#define TRAZO_PUNTOS 10000
#define GROSOR 2.5
#define GROSOR_MAXIMO 200

/* numero_trazo de mesa_guardar.py: solo un número de verdad (ni un texto ni un booleano), finito y por debajo de 1e6. Más
   estricto que numero() a propósito: así nunca hay que pasar un trazo a Python */
static int numero_trazo(const nodo *v, double *x)
{
	if (!v || v->tipo != JN_NUMERO || v->raro || !isfinite(v->numero) || fabs(v->numero) >= 1e6) return 0;
	*x = v->entero && v->numero == 0 ? 0.0 : v->numero;   /* en Python, el int -0 es 0 */
	return 1;
}

static int es_trazo(const nodo *tipo)
{
	return tipo && tipo->tipo == JN_TEXTO && tipo->largo == 5 && memcmp(tipo->texto, "trazo", 5) == 0;
}

/* Lo que se contesta (TRAZO_MAL de mesa_guardar.py), con el número de la marca en «poner», desde 1 */
static const char *const TRAZO_SIN_PUNTOS = "Un trazo a mano sin puntos (la marca %d del encargo): no se ha guardado nada.";
static const char *const TRAZO_DEMASIADOS =
	"Un trazo a mano con más de 10 000 puntos (la marca %d del encargo): no se ha guardado nada.";
static const char *const TRAZO_MAL_ESCRITO = "Un trazo a mano mal escrito (la marca %d del encargo; «trazos» es una lista de "
	"trazos, y cada punto, [x, y], dos números): no se ha guardado nada.";
static const char *const TRAZO_GROSOR =
	"Un trazo a mano con un grosor raro (la marca %d del encargo; más de 0 y hasta 200 puntos): no se ha guardado nada.";
static const char *const TRAZO_OPACIDAD =
	"Un trazo a mano con una opacidad rara (la marca %d del encargo; más de 0 y hasta 1): no se ha guardado nada.";

/* Lo que tiene mal una marca de tipo trazo, o NULL: los puntos, trazo a trazo (sin puntos, demasiados, mal escritos), el
   grosor y la opacidad, por ese orden */
static const char *trazo_mal(nodo *o)
{
	nodo *t = j_clave(o, "trazos");
	if (!t || t->tipo == JN_NULO || (t->tipo == JN_LISTA && t->n == 0)) return TRAZO_SIN_PUNTOS;
	if (t->tipo != JN_LISTA) return TRAZO_MAL_ESCRITO;
	size_t total = 0;
	double v;
	for (size_t i = 0; i < t->n; i++)
	{
		nodo *trazo = t->hijos[i];
		if (trazo->tipo != JN_LISTA) return TRAZO_MAL_ESCRITO;
		if (trazo->n == 0) return TRAZO_SIN_PUNTOS;
		total += trazo->n;
		if (total > TRAZO_PUNTOS) return TRAZO_DEMASIADOS;
		for (size_t j = 0; j < trazo->n; j++)
		{
			nodo *p = trazo->hijos[j];
			if (p->tipo != JN_LISTA || p->n != 2 || !numero_trazo(p->hijos[0], &v) || !numero_trazo(p->hijos[1], &v))
				return TRAZO_MAL_ESCRITO;
		}
	}
	nodo *g = j_clave(o, "grosor");
	if (g && g->tipo != JN_NULO && !(numero_trazo(g, &v) && v > 0 && v <= GROSOR_MAXIMO)) return TRAZO_GROSOR;
	nodo *op = j_clave(o, "opacidad");
	if (op && op->tipo != JN_NULO && !(numero_trazo(op, &v) && v > 0 && v <= 1)) return TRAZO_OPACIDAD;
	return NULL;
}

/* revisar_trazos de mesa_guardar.py: antes que nada del encargo, el primer trazo a mano que esté mal (1 y su mensaje en
   `mensaje`) o 0 si todos están bien. Se contesta «trazo» sin abrir el PDF; nunca «usar-python» */
static int revisar_trazos(nodo *raiz, char *mensaje, size_t tam)
{
	nodo *poner = j_clave(raiz, "poner");
	if (!poner || poner->tipo != JN_LISTA) return 0;   /* sin una lista no hay marcas (el resto, como siempre) */
	for (size_t k = 0; k < poner->n; k++)
	{
		nodo *o = poner->hijos[k];
		if (o->tipo != JN_OBJETO || !es_trazo(j_clave(o, "tipo"))) continue;
		const char *mal = trazo_mal(o);
		if (mal)
		{
			snprintf(mensaje, tam, mal, (int)(k + 1));
			return 1;
		}
	}
	return 0;
}

static int leer_encargo(nodo *raiz, encargo *e, monton *m, const char **motivo)
{
	*motivo = "sin memoria";
	if (!raiz || raiz->tipo != JN_OBJETO) { *motivo = "el encargo no es un objeto"; return 0; }
	nodo *pdf = j_clave(raiz, "pdf");
	if (j_verdad(pdf) && (pdf->tipo != JN_TEXTO || pdf->sustituto || memchr(pdf->texto, 0, pdf->largo)))
	{
		*motivo = "una ruta rara";
		return 0;
	}
	e->pdf = j_verdad(pdf) ? pdf->texto : "";
	e->pdf_n = j_verdad(pdf) ? pdf->largo : 0;

	nodo *quitar = j_clave(raiz, "quitar");
	if (j_verdad(quitar))
	{
		if (quitar->tipo != JN_LISTA) { *motivo = "«quitar» no es una lista"; return 0; }
		e->n_quitar = quitar->n;
		e->quitar = reservar(m, (quitar->n + 1) * sizeof(char *));
		e->quitar_n = reservar(m, (quitar->n + 1) * sizeof(size_t));
		if (!e->quitar || !e->quitar_n) return 0;
		for (size_t k = 0; k < quitar->n; k++)
		{
			nodo *v = quitar->hijos[k];
			if (v->tipo != JN_TEXTO || v->sustituto) { *motivo = "un id para quitar que no es un texto"; return 0; }
			e->quitar[k] = v->texto;
			e->quitar_n[k] = v->largo;
		}
	}

	nodo *poner = j_clave(raiz, "poner");
	if (j_verdad(poner))
	{
		if (poner->tipo != JN_LISTA) { *motivo = "«poner» no es una lista"; return 0; }
		e->poner = reservar(m, (poner->n + 1) * sizeof(marca));
		if (!e->poner) return 0;
		for (size_t k = 0; k < poner->n; k++)
		{
			nodo *o = poner->hijos[k];
			if (o->tipo != JN_OBJETO) continue;      /* isinstance(marca, dict): las demás no cuentan */
			marca *mc = &e->poner[e->n_poner++];
			const char *id;
			size_t id_n, a, b;
			if (!j_texto_py(j_clave(o, "id"), &id, &id_n, motivo)) return 0;
			quitar_espacios(id, id_n, &a, &b);
			mc->id = id + a;
			mc->id_n = b;
			nodo *tipo = j_clave(o, "tipo");
			if (j_verdad(tipo))
			{
				if (tipo->tipo != JN_TEXTO || tipo->sustituto) { *motivo = "un tipo que no es un texto"; return 0; }
				mc->tipo = tipo->texto;
				mc->tipo_n = tipo->largo;
				if (mc->tipo_n == 7 && memcmp(mc->tipo, "encargo", 7) == 0) { mc->tipo = "mensaje"; mc->tipo_n = 7; }
			}
			else { mc->tipo = "resaltado"; mc->tipo_n = 9; }
			if (!j_texto_py(j_clave(o, "comentario"), &mc->comentario, &mc->comentario_n, motivo)) return 0;
			if (!j_texto_py(j_clave(o, "texto"), &mc->texto, &mc->texto_n, motivo)) return 0;
			nodo *color = j_clave(o, "color");
			if (j_verdad(color) && (color->tipo != JN_TEXTO || color->sustituto)) { *motivo = "un color raro"; return 0; }
			mc->color = j_verdad(color) ? color : NULL;
			if (!j_numero_py(j_clave(o, "tamano"), &mc->tamano, motivo)) return 0;
			if (es_trazo(tipo))
			{
				/* lo escrito a mano: ya revisado (revisar_trazos); si faltan el grosor o la opacidad, los de siempre */
				double v;
				mc->trazos = j_clave(o, "trazos");
				mc->grosor = numero_trazo(j_clave(o, "grosor"), &v) ? v : GROSOR;
				mc->opacidad = numero_trazo(j_clave(o, "opacidad"), &v) ? v : 1.0;
			}
			nodo *lineas = j_clave(o, "lineas");
			if (j_verdad(lineas))
			{
				if (lineas->tipo != JN_LISTA) { *motivo = "«lineas» no es una lista"; return 0; }
				mc->lineas = reservar(m, (lineas->n + 1) * sizeof(linea));
				if (!mc->lineas) return 0;
				mc->n_lineas = lineas->n;
				for (size_t j = 0; j < lineas->n; j++)
				{
					nodo *l = lineas->hijos[j];
					if (l->tipo != JN_OBJETO) { *motivo = "una línea que no es un objeto"; return 0; }
					linea *ln = &mc->lineas[j];
					if (!j_numero_py(j_clave(l, "pagina"), &ln->pagina, motivo) ||
					    !j_numero_py(j_clave(l, "x"), &ln->x, motivo) || !j_numero_py(j_clave(l, "y"), &ln->y, motivo) ||
					    !j_numero_py(j_clave(l, "ancho"), &ln->ancho, motivo) ||
					    !j_numero_py(j_clave(l, "alto"), &ln->alto, motivo)) return 0;
				}
			}
		}
	}
	return 1;
}

/* color(hexa, defecto) de mesa_guardar.py */
static void leer_color(nodo *v, const double defecto[3], double res[3])
{
	res[0] = defecto[0]; res[1] = defecto[1]; res[2] = defecto[2];
	if (!v) return;
	size_t a, b;
	quitar_espacios(v->texto, v->largo, &a, &b);
	const char *s = v->texto + a;
	if (b == 7 && s[0] == '#') { s++; b = 6; }
	if (b != 6) return;
	unsigned x = 0;
	for (int k = 0; k < 6; k++)
	{
		char c = s[k];
		x <<= 4;
		if (c >= '0' && c <= '9') x |= (unsigned)(c - '0');
		else if (c >= 'a' && c <= 'f') x |= (unsigned)(c - 'a' + 10);
		else if (c >= 'A' && c <= 'F') x |= (unsigned)(c - 'A' + 10);
		else return;
	}
	res[0] = ((x >> 16) & 255) / 255.0;
	res[1] = ((x >> 8) & 255) / 255.0;
	res[2] = (x & 255) / 255.0;
}

static const double AMARILLO[3] = { 0.949, 0.788, 0.298 };
static const double MAGENTA[3] = { 0.839, 0.2, 0.424 };
static const double ROJO[3] = { 0.878, 0.192, 0.192 };
static const double TINTA[3] = { 0.11, 0.11, 0.12 };
#define OPACIDAD 0.45
#define LADO_NOTA 20

static int es(const char *s, size_t n, const char *t) { return strlen(t) == n && memcmp(s, t, n) == 0; }

/* ------------------------------------------------------------------------------------------------------------------------
 * El PDF
 * ------------------------------------------------------------------------------------------------------------------------ */

typedef struct { int pno, xref; } sitio;
typedef struct { sitio *s; size_t n, cap; } sitios;

typedef struct {
	char *clave; size_t clave_n;
	sitios hay;
	int fuera;           /* quitada con indice.pop */
} entrada;

typedef struct {
	fz_context *ctx;
	fz_document *doc;
	pdf_document *pdf;
	int paginas;
	int leido;           /* Pdf.indice no es None */
	entrada *ind; size_t n_ind, cap_ind;
	monton *m;
	char motivo[200];    /* por qué va a Python */
} estado;

#define A_PYTHON(e, ...) do { snprintf((e)->motivo, sizeof (e)->motivo, __VA_ARGS__); \
	fz_throw((e)->ctx, FZ_ERROR_ARGUMENT, "usar-python"); } while (0)

static void sitios_mas(estado *e, sitios *l, int pno, int xref)
{
	if (l->n == l->cap)
	{
		size_t cap = l->cap ? l->cap * 2 : 4;
		sitio *s = reservar(e->m, cap * sizeof(sitio));
		if (!s) A_PYTHON(e, "sin memoria");
		if (l->n) memcpy(s, l->s, l->n * sizeof(sitio));
		l->s = s;
		l->cap = cap;
	}
	l->s[l->n].pno = pno;
	l->s[l->n].xref = xref;
	l->n++;
}

static entrada *indice_buscar(estado *e, const char *clave, size_t n)
{
	for (size_t k = 0; k < e->n_ind; k++)
		if (!e->ind[k].fuera && e->ind[k].clave_n == n && memcmp(e->ind[k].clave, clave, n) == 0) return &e->ind[k];
	return NULL;
}

/* self.indice.setdefault(clave, []).append((pno, xref)) */
static void indice_poner(estado *e, const char *clave, size_t n, int pno, int xref)
{
	entrada *en = indice_buscar(e, clave, n);
	if (!en)
	{
		if (e->n_ind == e->cap_ind)
		{
			size_t cap = e->cap_ind ? e->cap_ind * 2 : 64;
			entrada *x = reservar(e->m, cap * sizeof(entrada));
			if (!x) A_PYTHON(e, "sin memoria");
			if (e->n_ind) memcpy(x, e->ind, e->n_ind * sizeof(entrada));
			e->ind = x;
			e->cap_ind = cap;
		}
		en = &e->ind[e->n_ind++];
		en->clave = reservar(e->m, n + 1);
		if (!en->clave) A_PYTHON(e, "sin memoria");
		memcpy(en->clave, clave, n);
		en->clave_n = n;
	}
	sitios_mas(e, &en->hay, pno, xref);
}

/* doc[pno] (Document.load_page: fz_load_page); se suelta con soltar_pagina, como cuando Python deja de usar la página */
static pdf_page *cargar_pagina(estado *e, int pno)
{
	return (pdf_page *)fz_load_page(e->ctx, e->doc, pno);
}

static void soltar_pagina(estado *e, pdf_page *p)
{
	if (p) fz_drop_page(e->ctx, &p->super);
}

/* JM_norm_rotation(JM_page_rotation(page)) */
static int giro_pagina(estado *e, pdf_page *p)
{
	int g = pdf_to_int(e->ctx, pdf_dict_get_inheritable(e->ctx, p->obj, PDF_NAME(Rotate)));
	while (g < 0) g += 360;
	while (g >= 360) g -= 360;
	if (g % 90 != 0) return 0;
	return g;
}

/* JM_mediabox y JM_cropbox (las de extra, que usa PyMuPDF: en float) */
static fz_rect caja_medios(fz_context *ctx, pdf_obj *page_obj)
{
	fz_rect m = pdf_to_rect(ctx, pdf_dict_get_inheritable(ctx, page_obj, PDF_NAME(MediaBox)));
	if (fz_is_empty_rect(m) || fz_is_infinite_rect(m)) { m.x0 = 0; m.y0 = 0; m.x1 = 612; m.y1 = 792; }
	fz_rect r;
	r.x0 = fz_min(m.x0, m.x1);
	r.y0 = fz_min(m.y0, m.y1);
	r.x1 = fz_max(m.x0, m.x1);
	r.y1 = fz_max(m.y0, m.y1);
	if (r.x1 - r.x0 < 1 || r.y1 - r.y0 < 1) r = fz_unit_rect;
	return r;
}

static fz_rect caja_recorte(fz_context *ctx, pdf_obj *page_obj)
{
	fz_rect m = caja_medios(ctx, page_obj);
	fz_rect c = pdf_to_rect(ctx, pdf_dict_get_inheritable(ctx, page_obj, PDF_NAME(CropBox)));
	if (fz_is_infinite_rect(c) || fz_is_empty_rect(c)) c = m;
	float y0 = m.y1 - c.y1;
	float y1 = m.y1 - c.y0;
	c.y0 = y0;
	c.y1 = y1;
	return c;
}

/* Page.transformation_matrix: la de la página sin girar (con giro, PyMuPDF da la de voltear la altura de su CropBox) */
static fz_matrix matriz_pagina(estado *e, pdf_page *p)
{
	if (giro_pagina(e, p) == 0)
	{
		fz_rect mb = fz_unit_rect;
		fz_matrix ctm = fz_identity;
		pdf_page_transform(e->ctx, p, &mb, &ctm);
		return ctm;
	}
	fz_rect c = caja_recorte(e->ctx, p->obj);
	double alto = (double)c.y1 - (double)c.y0;
	if (alto < 0) alto = 0;
	return fz_make_matrix(1, 0, 0, -1, 0, (float)alto);
}

/* JM_rotate_page_matrix (la de Annot.set_rect) */
static fz_matrix matriz_giro(estado *e, pdf_page *p)
{
	int g = giro_pagina(e, p);
	if (g == 0) return fz_identity;
	fz_rect c = caja_recorte(e->ctx, p->obj);
	float w = (float)fabs((double)c.x1 - (double)c.x0);
	float h = (float)fabs((double)c.y1 - (double)c.y0);
	if (g == 90) return fz_make_matrix(0, 1, -1, 0, h, 0);
	if (g == 180) return fz_make_matrix(-1, 0, 0, -1, w, h);
	return fz_make_matrix(0, -1, 1, 0, 0, w);
}

/* La anotación de MuPDF de una página con ese xref (JM_get_annot_by_xref: si no está, Python falla) */
static pdf_annot *anotacion(estado *e, pdf_page *p, int xref)
{
	for (pdf_annot *a = pdf_first_annot(e->ctx, p); a; a = pdf_next_annot(e->ctx, a))
		if (pdf_to_num(e->ctx, pdf_annot_obj(e->ctx, a)) == xref) return a;
	A_PYTHON(e, "una anotación de /Annots que MuPDF no carga");
}

/* Page.annots(): los xref de /Annots con un /Subtype conocido, menos enlaces, ventanitas y campos (JM_get_annot_xref_list),
   y cada una cargada (load_annot) */
static size_t anotaciones(estado *e, pdf_page *p, int **xrefs)
{
	fz_context *ctx = e->ctx;
	pdf_obj *annots = pdf_dict_get(ctx, p->obj, PDF_NAME(Annots));
	int n = pdf_array_len(ctx, annots);
	int *res = reservar(e->m, ((size_t)n + 1) * sizeof(int));
	if (!res) A_PYTHON(e, "sin memoria");
	size_t k = 0;
	for (int i = 0; i < n; i++)
	{
		pdf_obj *o = pdf_array_get(ctx, annots, i);
		int xref = pdf_to_num(ctx, o);
		pdf_obj *sub = pdf_dict_get(ctx, o, PDF_NAME(Subtype));
		if (!sub) continue;
		enum pdf_annot_type t = pdf_annot_type_from_string(ctx, pdf_to_name(ctx, sub));
		if (t == PDF_ANNOT_UNKNOWN || t == PDF_ANNOT_LINK || t == PDF_ANNOT_POPUP || t == PDF_ANNOT_WIDGET) continue;
		if (xref <= 0) A_PYTHON(e, "una anotación sin xref");
		anotacion(e, p, xref);
		res[k++] = xref;
	}
	*xrefs = res;
	return k;
}

/* El nombre de la clase de una anotación (Annot.type[1]) */
static const char *clase(estado *e, pdf_annot *a)
{
	return pdf_string_from_annot_type(e->ctx, pdf_annot_type(e->ctx, a));
}

/* pdf_print_obj(tight=1, ascii=0) a un buffer (JM_object_to_buffer) */
static fz_buffer *imprimir(estado *e, pdf_obj *o)
{
	fz_context *ctx = e->ctx;
	fz_buffer *b = fz_new_buffer(ctx, 512);
	fz_output *out = NULL;
	fz_var(out);
	fz_try(ctx)
	{
		out = fz_new_output_with_buffer(ctx, b);
		pdf_print_obj(ctx, out, o, 1, 0);
		fz_close_output(ctx, out);
	}
	fz_always(ctx)
		fz_drop_output(ctx, out);
	fz_catch(ctx)
	{
		fz_drop_buffer(ctx, b);
		fz_rethrow(ctx);
	}
	fz_terminate_buffer(ctx, b);
	return b;
}

static int blanco_py_byte(unsigned char c) { return c == ' ' || (c >= 9 && c <= 13) || (c >= 0x1C && c <= 0x1F); }

/* Pdf.rect_pdf: el /Rect tal como está en el PDF (Document.xref_get_key, impreso y leído con float()), normalizado */
static int rect_pdf(estado *e, int xref, double r[4])
{
	fz_context *ctx = e->ctx;
	if (xref < 1 || xref >= pdf_xref_len(ctx, e->pdf)) A_PYTHON(e, "xref fuera del documento");
	pdf_obj *o = pdf_load_object(ctx, e->pdf, xref);
	int bien = 0;
	fz_buffer *b = NULL;
	fz_var(b);
	fz_var(bien);
	fz_try(ctx)
	{
		pdf_obj *rect = pdf_dict_getp(ctx, o, "Rect");
		if (rect && !pdf_is_indirect(ctx, rect) && pdf_is_array(ctx, rect))
		{
			b = imprimir(e, rect);
			unsigned char *d;
			size_t n = fz_buffer_storage(ctx, b, &d);
			size_t a = 0, z = n;
			while (a < z && (d[a] == '[' || d[a] == ']' || d[a] == ' ')) a++;
			while (z > a && (d[z - 1] == '[' || d[z - 1] == ']' || d[z - 1] == ' ')) z--;
			double v[4];
			int k = 0, mal = 0;
			size_t i = a;
			while (i < z && !mal)
			{
				while (i < z && blanco_py_byte(d[i])) i++;
				if (i >= z) break;
				size_t j = i;
				while (j < z && !blanco_py_byte(d[j])) j++;
				double x = 0;
				int f = float_py((const char *)d + i, j - i, &x);
				if (f < 0) A_PYTHON(e, "un /Rect que Python leería de otra forma");
				if (f == 0 || k >= 4) mal = 1;
				else v[k++] = x;
				i = j;
			}
			if (!mal && k == 4)
			{
				r[0] = fmin(v[0], v[2]);
				r[1] = fmin(v[1], v[3]);
				r[2] = fmax(v[0], v[2]);
				r[3] = fmax(v[1], v[3]);
				bien = 1;
			}
		}
	}
	fz_always(ctx)
	{
		fz_drop_buffer(ctx, b);
		pdf_drop_obj(ctx, o);
	}
	fz_catch(ctx)
		fz_rethrow(ctx);
	return bien;
}

/* El id de respaldo de la Mesa: «p<página>-<Clase>-<x0>,<y0>,<x1>,<y1>», con un decimal («%.1f» % (v + 0.0)) */
static void id_respaldo(cadena *c, int pno, const char *cl, const double r[4])
{
	c_printf(c, "p%d-%s-%.1f,%.1f,%.1f,%.1f", pno + 1, cl, r[0] + 0.0, r[1] + 0.0, r[2] + 0.0, r[3] + 0.0);
}

/* Pdf.leer: id → [(página, xref)] de todas las anotaciones que lee la Mesa */
static void leer(estado *e)
{
	fz_context *ctx = e->ctx;
	e->leido = 1;
	for (int pno = 0; pno < e->paginas; pno++)
	{
		pdf_page *p = cargar_pagina(e, pno);
		cadena c = { 0 };
		fz_try(ctx)
		{
			int *xrefs;
			size_t n = anotaciones(e, p, &xrefs);
			for (size_t k = 0; k < n; k++)
			{
				pdf_annot *a = anotacion(e, p, xrefs[k]);
				const char *nm = pdf_to_text_string(ctx, pdf_dict_gets(ctx, pdf_annot_obj(ctx, a), "NM"));
				size_t nm_n = strlen(nm);
				if (!utf8_valido((const unsigned char *)nm, nm_n)) A_PYTHON(e, "un /NM que no es UTF-8");
				size_t ia, largo;
				quitar_espacios(nm, nm_n, &ia, &largo);
				if (largo)
				{
					indice_poner(e, nm + ia, largo, pno, xrefs[k]);
					continue;
				}
				double r[4];
				if (!rect_pdf(e, xrefs[k], r)) continue;
				c.n = 0;
				id_respaldo(&c, pno, clase(e, a), r);
				if (c.sin_memoria) A_PYTHON(e, "sin memoria");
				indice_poner(e, c.s, c.n, pno, xrefs[k]);
			}
		}
		fz_always(ctx)
		{
			free(c.s);
			soltar_pagina(e, p);
		}
		fz_catch(ctx)
			fz_rethrow(ctx);
	}
}

/* Pdf.buscar: las anotaciones (página, xref) de una marca que ya está en el PDF; con la regla del id de respaldo
   (RESPALDO: ^p(\d+)-([A-Za-z]+)-(-?[\d.]+),(-?[\d.]+),(-?[\d.]+),(-?[\d.]+)$, con 1 punto de margen) */
static sitios buscar(estado *e, const char *id, size_t n)
{
	fz_context *ctx = e->ctx;
	sitios res = { 0 };
	if (!e->leido) leer(e);
	entrada *en = indice_buscar(e, id, n);
	if (en)
	{
		for (size_t k = 0; k < en->hay.n; k++) sitios_mas(e, &res, en->hay.s[k].pno, en->hay.s[k].xref);
		return res;
	}
	/* el $ de Python también vale antes de un salto de línea final */
	size_t m = n;
	if (m > 0 && id[m - 1] == '\n') m--;
	for (size_t k = 0; k < m; k++)
		if ((unsigned char)id[k] >= 0x80)
		{
			if (id[0] == 'p') A_PYTHON(e, "un id con letras de fuera del ASCII");
			return res;
		}
	if (m < 1 || id[0] != 'p') return res;
	size_t i = 1;
	size_t d0 = i;
	while (i < m && id[i] >= '0' && id[i] <= '9') i++;
	if (i == d0 || i >= m || id[i] != '-') return res;
	size_t d1 = i;
	i++;
	size_t t0 = i;
	while (i < m && ((id[i] >= 'A' && id[i] <= 'Z') || (id[i] >= 'a' && id[i] <= 'z'))) i++;
	if (i == t0 || i >= m || id[i] != '-') return res;
	size_t t1 = i;
	i++;
	size_t g0[4], g1[4];
	for (int k = 0; k < 4; k++)
	{
		g0[k] = i;
		if (i < m && id[i] == '-') i++;
		size_t c0 = i;
		while (i < m && ((id[i] >= '0' && id[i] <= '9') || id[i] == '.')) i++;
		if (i == c0) return res;
		g1[k] = i;
		if (k < 3) { if (i >= m || id[i] != ',') return res; i++; }
	}
	if (i != m) return res;
	/* int(m.group(1)) - 1; los números, con float() (que puede fallar: entonces falla también Python) */
	long pno = 0;
	for (size_t k = d0; k < d1; k++)
	{
		pno = pno * 10 + (id[k] - '0');
		if (pno > 1000000000L) { pno = 1000000000L; }
	}
	pno -= 1;
	char tipo[64];
	size_t tn = t1 - t0;
	if (tn >= sizeof tipo) return res;
	memcpy(tipo, id + t0, tn);
	tipo[tn] = 0;
	double buscado[4];
	for (int k = 0; k < 4; k++)
		if (float_py(id + g0[k], g1[k] - g0[k], &buscado[k]) != 1) A_PYTHON(e, "un id de respaldo que Python no lee");
	if (pno < 0 || pno >= e->paginas) return res;
	pdf_page *p = cargar_pagina(e, (int)pno);
	fz_try(ctx)
	{
		int *xrefs;
		size_t na = anotaciones(e, p, &xrefs);
		for (size_t k = 0; k < na; k++)
		{
			pdf_annot *a = anotacion(e, p, xrefs[k]);
			if (strcmp(clase(e, a), tipo) != 0) continue;
			double r[4];
			if (!rect_pdf(e, xrefs[k], r)) continue;
			if (fabs(r[0] - buscado[0]) <= 1.0 && fabs(r[1] - buscado[1]) <= 1.0 && fabs(r[2] - buscado[2]) <= 1.0 &&
			    fabs(r[3] - buscado[3]) <= 1.0)
				sitios_mas(e, &res, (int)pno, xrefs[k]);
		}
	}
	fz_always(ctx)
		soltar_pagina(e, p);
	fz_catch(ctx)
		fz_rethrow(ctx);
	return res;
}

/* Page.delete_annot: primero las respuestas (/IRT, JM_find_annot_irt), luego la anotación */
static void borrar_anotacion(estado *e, pdf_page *p, pdf_annot *a)
{
	fz_context *ctx = e->ctx;
	pdf_obj *obj = pdf_annot_obj(ctx, a);
	for (;;)
	{
		pdf_annot *irt = NULL;
		for (pdf_annot *x = pdf_first_annot(ctx, p); x; x = pdf_next_annot(ctx, x))
		{
			pdf_obj *o = pdf_dict_gets(ctx, pdf_annot_obj(ctx, x), "IRT");
			if (o && !pdf_objcmp(ctx, o, obj)) { irt = x; break; }
		}
		if (!irt) break;
		if (irt == a) A_PYTHON(e, "una anotación que responde a sí misma");
		pdf_delete_annot(ctx, p, irt);
	}
	pdf_delete_annot(ctx, p, a);
}

/* Lo que se guarda de una marca borrada para rehacerla (Pdf.quitar: el autor y la fecha) */
typedef struct { char *titulo; char *fecha; } datos_antes;

static char *copiar_texto(estado *e, const char *s, size_t n)
{
	char *c = reservar(e->m, n + 1);
	if (!c) A_PYTHON(e, "sin memoria");
	if (n) memcpy(c, s, n);
	return c;
}

/* Pdf.quitar: borra las anotaciones de una marca y devuelve su autor y su fecha, si los tenían */
static datos_antes quitar(estado *e, const char *id, size_t n)
{
	fz_context *ctx = e->ctx;
	datos_antes antes = { NULL, NULL };
	sitios s = buscar(e, id, n);
	for (size_t k = 0; k < s.n; k++)
	{
		pdf_page *p = cargar_pagina(e, s.s[k].pno);
		fz_try(ctx)
		{
			pdf_annot *a = anotacion(e, p, s.s[k].xref);
			if (!antes.titulo && !antes.fecha)
			{
				pdf_obj *obj = pdf_annot_obj(ctx, a);
				const char *t = pdf_to_text_string(ctx, pdf_dict_get(ctx, obj, PDF_NAME(T)));
				const char *f = pdf_to_text_string(ctx, pdf_dict_gets(ctx, obj, "CreationDate"));
				if (!utf8_valido((const unsigned char *)t, strlen(t)) || !utf8_valido((const unsigned char *)f, strlen(f)))
					A_PYTHON(e, "un autor o una fecha que no son UTF-8");
				if (*t) antes.titulo = copiar_texto(e, t, strlen(t));
				if (*f) antes.fecha = copiar_texto(e, f, strlen(f));
			}
			borrar_anotacion(e, p, a);
		}
		fz_always(ctx)
			soltar_pagina(e, p);
		fz_catch(ctx)
			fz_rethrow(ctx);
	}
	if (e->leido)
	{
		entrada *en = indice_buscar(e, id, n);
		if (en) en->fuera = 1;
	}
	return antes;
}

/* Las rarezas de Python con el objeto impreso (JM_EscapeStrFromBuffer: raw_unicode_escape con «replace»; después,
   bytes(..., "utf8")) */
static void como_python(estado *e, const unsigned char *b, size_t n, cadena *out)
{
	size_t i = 0;
	while (i < n)
	{
		unsigned c = b[i++];
		if (c != '\\' || i >= n) { utf8_poner(out, (int)c); continue; }
		unsigned c2 = b[i++];
		int cuenta = c2 == 'u' ? 4 : c2 == 'U' ? 8 : 0;
		if (!cuenta) { utf8_poner(out, '\\'); utf8_poner(out, (int)c2); continue; }
		unsigned long v = 0;
		int k = 0;
		while (k < cuenta && i < n)
		{
			unsigned d = b[i];
			int x = d >= '0' && d <= '9' ? (int)(d - '0') : d >= 'a' && d <= 'f' ? (int)(d - 'a' + 10) :
				d >= 'A' && d <= 'F' ? (int)(d - 'A' + 10) : -1;
			if (x < 0) break;
			v = v * 16 + (unsigned)x;
			i++;
			k++;
		}
		if (k < cuenta || v > 0x10FFFF) { utf8_poner(out, 0xFFFD); continue; }
		if (v >= 0xD800 && v <= 0xDFFF) A_PYTHON(e, "un sustituto suelto al poner una clave");
		utf8_poner(out, (int)v);
	}
}

/* Document.xref_set_key(xref, clave, valor) → JM_set_object_value: se pone un texto que se ve, se imprime el objeto, se
   cambia ese texto por el valor, se vuelve a leer y sustituye al objeto (pdf_update_object) */
static void poner_clave(estado *e, int xref, const char *clave, const char *valor)
{
	fz_context *ctx = e->ctx;
	static const char *ojo = "fitz: replace me!";
	if (xref < 1 || xref >= pdf_xref_len(ctx, e->pdf)) A_PYTHON(e, "xref fuera del documento");
	pdf_obj *obj = pdf_load_object(ctx, e->pdf, xref);
	pdf_obj *nuevo = NULL;
	fz_buffer *b = NULL, *b2 = NULL;
	fz_stream *st = NULL;
	cadena c = { 0 }, cambiado = { 0 }, busca = { 0 }, pon = { 0 };
	pdf_lexbuf lb;
	int con_lb = 0;
	fz_var(nuevo);
	fz_var(b);
	fz_var(b2);
	fz_var(st);
	fz_var(con_lb);
	fz_try(ctx)
	{
		pdf_obj *t = pdf_new_text_string(ctx, ojo);
		pdf_dict_putp_drop(ctx, obj, clave, t);
		pdf_obj *prueba = pdf_dict_getp(ctx, obj, clave);
		if (!pdf_is_string(ctx, prueba) || strcmp(pdf_to_text_string(ctx, prueba), ojo) != 0)
			A_PYTHON(e, "no se pudo poner una clave");
		b = imprimir(e, obj);
		unsigned char *d;
		size_t n = fz_buffer_storage(ctx, b, &d);
		como_python(e, d, n, &c);
		c_printf(&busca, "/%s(%s)", clave, ojo);
		c_printf(&pon, "/%s %s", clave, valor);
		if (c.sin_memoria || busca.sin_memoria || pon.sin_memoria) A_PYTHON(e, "sin memoria");
		char *donde = c.s ? strstr(c.s, busca.s) : NULL;
		if (donde)
		{
			c_bytes(&cambiado, c.s, (size_t)(donde - c.s));
			c_bytes(&cambiado, pon.s, pon.n);
			c_texto(&cambiado, donde + busca.n);
		}
		else c_bytes(&cambiado, c.s ? c.s : "", c.n);
		if (cambiado.sin_memoria) A_PYTHON(e, "sin memoria");
		b2 = fz_new_buffer_from_copied_data(ctx, (const unsigned char *)cambiado.s, cambiado.n);
		st = fz_open_buffer(ctx, b2);
		pdf_lexbuf_init(ctx, &lb, PDF_LEXBUF_SMALL);
		con_lb = 1;
		nuevo = pdf_parse_stm_obj(ctx, e->pdf, st, &lb);
		if (!nuevo) A_PYTHON(e, "no se pudo leer el objeto otra vez");
		pdf_update_object(ctx, e->pdf, xref, nuevo);
	}
	fz_always(ctx)
	{
		if (con_lb) pdf_lexbuf_fin(ctx, &lb);
		fz_drop_stream(ctx, st);
		fz_drop_buffer(ctx, b2);
		fz_drop_buffer(ctx, b);
		pdf_drop_obj(ctx, nuevo);
		pdf_drop_obj(ctx, obj);
		free(c.s);
		free(cambiado.s);
		free(busca.s);
		free(pon.s);
	}
	fz_catch(ctx)
		fz_rethrow(ctx);
}

/* _format_g de PyMuPDF (mupdf.fz_format_double("%g", v), con la cuenta de MuPDF), separados por espacios, entre corchetes */
static void colores_pdf(fz_context *ctx, const double c[3], char *out, size_t tam)
{
	char a[64], b[64], d[64];
	fz_snprintf(a, sizeof a, "%g", c[0]);
	fz_snprintf(b, sizeof b, "%g", c[1]);
	fz_snprintf(d, sizeof d, "%g", c[2]);
	snprintf(out, tam, "[%s %s %s]", a, b, d);
}

/* get_pdf_str(s): el texto de PDF del /NM («(…)» con escapes y octales, o «<feff…>» si lleva letras de más de 255) */
static void texto_pdf(const char *s, size_t n, cadena *out)
{
	const unsigned char *u = (const unsigned char *)s;
	if (n == 0) { c_texto(out, "()"); return; }
	size_t i = 0;
	int grande = 0;
	while (i < n) { int cp; i += utf8_siguiente(u + i, n - i, &cp); if (cp > 255) grande = 1; }
	if (grande)
	{
		c_texto(out, "<feff");
		i = 0;
		while (i < n)
		{
			int cp;
			i += utf8_siguiente(u + i, n - i, &cp);
			if (cp >= 0x10000)
			{
				int v = cp - 0x10000;
				c_printf(out, "%04x%04x", 0xD800 + (v >> 10), 0xDC00 + (v & 0x3FF));
			}
			else c_printf(out, "%04x", cp);
		}
		c_byte(out, '>');
		return;
	}
	c_byte(out, '(');
	i = 0;
	while (i < n)
	{
		int oc;
		i += utf8_siguiente(u + i, n - i, &oc);
		if (oc > 31 && oc < 127)
		{
			if (oc == '(' || oc == ')' || oc == '\\') c_byte(out, '\\');
			c_byte(out, (char)oc);
			continue;
		}
		if (oc > 127) { c_printf(out, "\\%03o", oc); continue; }
		if (oc == 8) c_texto(out, "\\b");
		else if (oc == 9) c_texto(out, "\\t");
		else if (oc == 10) c_texto(out, "\\n");
		else if (oc == 12) c_texto(out, "\\f");
		else if (oc == 13) c_texto(out, "\\r");
		else c_texto(out, "\\267");
	}
	c_byte(out, ')');
}

/* JM_add_annot_id(annot, "A"): un /NM «fitz-A<n>» que no tenga otra de la página (luego se cambia por el de la Mesa) */
static void poner_id_inicial(estado *e, pdf_page *p, pdf_annot *a)
{
	fz_context *ctx = e->ctx;
	pdf_obj *annots = pdf_dict_get(ctx, p->obj, PDF_NAME(Annots));
	int n = pdf_array_len(ctx, annots);
	char id[48];
	for (int i = 0;; i++)
	{
		snprintf(id, sizeof id, "fitz-A%d", i);
		int usado = 0;
		for (int k = 0; k < n && !usado; k++)
		{
			pdf_obj *nm = pdf_dict_gets(ctx, pdf_array_get(ctx, annots, k), "NM");
			if (nm && strcmp(pdf_to_text_string(ctx, nm), id) == 0) usado = 1;
		}
		if (!usado) break;
	}
	pdf_obj *s = pdf_new_string(ctx, id, strlen(id));
	pdf_dict_puts_drop(ctx, pdf_annot_obj(ctx, a), "NM", s);
	e->pdf->resynth_required = 0;
}

/* JM_update_stream(doc, obj, buffer, compress) */
static void actualizar_flujo(estado *e, pdf_obj *obj, fz_buffer *buf, int comprimir)
{
	fz_context *ctx = e->ctx;
	if (comprimir)
	{
		unsigned char *d;
		size_t largo = fz_buffer_storage(ctx, buf, &d);
		if (largo > 30)
		{
			size_t clargo = 0;
			unsigned char *datos = fz_new_deflated_data_from_buffer(ctx, &clargo, buf, FZ_DEFLATE_BEST);
			if (datos && clargo)
			{
				fz_buffer *cb = fz_new_buffer_from_data(ctx, datos, clargo);
				int hecho = 0;
				fz_var(hecho);
				fz_try(ctx)
				{
					fz_resize_buffer(ctx, cb, clargo);
					if (clargo < largo)
					{
						pdf_dict_put(ctx, obj, PDF_NAME(Filter), PDF_NAME(FlateDecode));
						pdf_update_stream(ctx, e->pdf, obj, cb, 1);
						hecho = 1;
					}
				}
				fz_always(ctx)
					fz_drop_buffer(ctx, cb);
				fz_catch(ctx)
					fz_rethrow(ctx);
				if (hecho) return;
			}
			else if (datos)
				fz_free(ctx, datos);
		}
	}
	pdf_update_stream(ctx, e->pdf, obj, buf, 0);
}

/* Annot._setAP(buffer, rect=0): los fallos se callan, como en PyMuPDF */
static void poner_apariencia(estado *e, pdf_annot *a, fz_buffer *buf)
{
	fz_context *ctx = e->ctx;
	fz_try(ctx)
	{
		pdf_obj *ap = pdf_dict_getl(ctx, pdf_annot_obj(ctx, a), PDF_NAME(AP), PDF_NAME(N), NULL);
		if (!ap || !pdf_is_stream(ctx, ap)) fz_throw(ctx, FZ_ERROR_GENERIC, "sin /AP /N");
		actualizar_flujo(e, ap, buf, 1);
	}
	fz_catch(ctx)
		fz_ignore_error(ctx);
}

/* Annot._getAP: el contenido de /AP /N, o NULL si no es un flujo */
static fz_buffer *leer_apariencia(estado *e, pdf_annot *a)
{
	pdf_obj *ap = pdf_dict_getl(e->ctx, pdf_annot_obj(e->ctx, a), PDF_NAME(AP), PDF_NAME(N), NULL);
	if (!pdf_is_stream(e->ctx, ap)) return NULL;
	return pdf_load_stream(e->ctx, ap);
}

/* Annot.opacity: /CA si es un número; si no, -1 */
static double opacidad(estado *e, pdf_annot *a)
{
	pdf_obj *ca = pdf_dict_get(e->ctx, pdf_annot_obj(e->ctx, a), PDF_NAME(CA));
	if (pdf_is_number(e->ctx, ca)) return (double)pdf_to_real(e->ctx, ca);
	return -1;
}

/* Annot.blendmode: /BM de la anotación o el primero de los /ExtGState de su apariencia; 0 si no hay ninguno */
static int mezcla(estado *e, pdf_annot *a, char *out, size_t tam)
{
	fz_context *ctx = e->ctx;
	pdf_obj *obj = pdf_annot_obj(ctx, a);
	out[0] = 0;
	pdf_obj *bm = pdf_dict_get(ctx, obj, PDF_NAME(BM));
	if (bm) { snprintf(out, tam, "%s", pdf_to_name(ctx, bm)); return 1; }
	pdf_obj *gs = pdf_dict_getl(ctx, obj, PDF_NAME(AP), PDF_NAME(N), PDF_NAME(Resources), PDF_NAME(ExtGState), NULL);
	if (pdf_is_dict(ctx, gs))
	{
		int n = pdf_dict_len(ctx, gs);
		for (int i = 0; i < n; i++)
		{
			pdf_obj *o1 = pdf_dict_get_val(ctx, gs, i);
			if (!pdf_is_dict(ctx, o1)) continue;
			int m = pdf_dict_len(ctx, o1);
			for (int j = 0; j < m; j++)
				if (!pdf_objcmp(ctx, pdf_dict_get_key(ctx, o1, j), PDF_NAME(BM)))
				{
					snprintf(out, tam, "%s", pdf_to_name(ctx, pdf_dict_get_val(ctx, o1, j)));
					return 1;
				}
		}
	}
	return 0;
}

/* Annot._update_appearance(opacity, blend_mode, fill_color=colors["fill"], rotate=-1), para las clases de la Mesa */
static void actualizar_apariencia(estado *e, pdf_annot *a, double op, const char *bm)
{
	fz_context *ctx = e->ctx;
	pdf_obj *obj = pdf_annot_obj(ctx, a);
	enum pdf_annot_type t = pdf_annot_type(ctx, a);
	/* colors["fill"] (/IC) y JM_color_FromSequence: con 0, 1, 3 o 4 partes (cada una fuera de 0…1 vale 1); si no, -1 */
	float relleno[4];
	int nrelleno = 0;
	pdf_obj *ic = pdf_dict_gets(ctx, obj, "IC");
	if (pdf_is_array(ctx, ic))
	{
		int n = pdf_array_len(ctx, ic);
		if (n == 0 || n == 1 || n == 3 || n == 4)
		{
			nrelleno = n;
			for (int k = 0; k < n; k++)
			{
				double v = (double)pdf_to_real(ctx, pdf_array_get(ctx, ic, k));
				relleno[k] = (float)(v < 0 || v > 1 ? 1 : v);
			}
		}
		else nrelleno = -1;
	}
	/* las clases de la Mesa no son de las que llevan relleno: se quita (y una nota que lo traía lo recupera, como en PyMuPDF) */
	pdf_dict_del(ctx, obj, PDF_NAME(IC));
	if (t == PDF_ANNOT_FREE_TEXT)
	{
		if (nrelleno > 0) A_PYTHON(e, "un cuadro de texto con relleno");
	}
	else if (nrelleno > 0)
	{
		pdf_obj *col = pdf_new_array(ctx, e->pdf, nrelleno);
		for (int k = 0; k < nrelleno; k++) pdf_array_push_real(ctx, col, relleno[k]);
		pdf_dict_put_drop(ctx, obj, PDF_NAME(IC), col);
	}
	pdf_dirty_annot(ctx, a);
	pdf_update_annot(ctx, a);
	int hay_bm = bm && *bm;
	if ((op < 0 || op >= 1) && !hay_bm) return;
	pdf_obj *ap = pdf_dict_getl(ctx, obj, PDF_NAME(AP), PDF_NAME(N), NULL);
	if (!ap) A_PYTHON(e, "una anotación sin apariencia");
	pdf_obj *rec = pdf_dict_get(ctx, ap, PDF_NAME(Resources));
	if (!rec) rec = pdf_dict_put_dict(ctx, ap, PDF_NAME(Resources), 2);
	pdf_obj *alp0 = pdf_new_dict(ctx, e->pdf, 3);
	fz_try(ctx)
	{
		if (op >= 0 && op < 1)
		{
			pdf_dict_put_real(ctx, alp0, PDF_NAME(CA), op);
			pdf_dict_put_real(ctx, alp0, PDF_NAME(ca), op);
			pdf_dict_put_real(ctx, obj, PDF_NAME(CA), op);
		}
		if (hay_bm)
		{
			pdf_dict_put_name(ctx, alp0, PDF_NAME(BM), bm);
			pdf_dict_put_name(ctx, obj, PDF_NAME(BM), bm);
		}
		pdf_obj *gs = pdf_dict_get(ctx, rec, PDF_NAME(ExtGState));
		if (!gs) gs = pdf_dict_put_dict(ctx, rec, PDF_NAME(ExtGState), 2);
		pdf_dict_put(ctx, gs, PDF_NAME(H), alp0);
	}
	fz_always(ctx)
		pdf_drop_obj(ctx, alp0);
	fz_catch(ctx)
		fz_rethrow(ctx);
}

/* Si la anotación tiene rayas en el borde (JM_annot_border: /Border con cuatro partes o /BS /D): Annot.update las metería en
   la apariencia, cosa que aquí no se copia */
static int con_rayas(estado *e, pdf_annot *a)
{
	fz_context *ctx = e->ctx;
	pdf_obj *obj = pdf_annot_obj(ctx, a);
	pdf_obj *b = pdf_dict_get(ctx, obj, PDF_NAME(Border));
	if (pdf_is_array(ctx, b) && pdf_array_len(ctx, b) == 4 && pdf_array_len(ctx, pdf_array_get(ctx, b, 3)) > 0) return 1;
	pdf_obj *bs = pdf_dict_get(ctx, obj, PDF_NAME(BS));
	if (bs && pdf_array_len(ctx, pdf_dict_get(ctx, bs, PDF_NAME(D))) > 0) return 1;
	return 0;
}

/* TOOLS._parse_da: color, letra y tamaño del /DA de un cuadro de texto. Devuelve las partes del color (1, 3 o 4); *tam_txt
   queda como lo escribiría Python después (str(float) si había «Tf»; si no, el int 12) */
static int leer_da(estado *e, pdf_annot *a, double col[4], char *letra, size_t tam_letra, char *tam_txt, size_t tam_tam)
{
	fz_context *ctx = e->ctx;
	pdf_obj *obj = pdf_annot_obj(ctx, a);
	pdf_obj *da = pdf_dict_get_inheritable(ctx, obj, PDF_NAME(DA));
	if (!da) da = pdf_dict_getl(ctx, pdf_trailer(ctx, e->pdf), PDF_NAME(Root), PDF_NAME(AcroForm), PDF_NAME(DA), NULL);
	const char *val = pdf_to_text_string(ctx, da);
	if (!*val) A_PYTHON(e, "un cuadro de texto sin /DA");
	size_t n = strlen(val);
	for (size_t k = 0; k < n; k++)
		if ((unsigned char)val[k] >= 0x80 || (val[k] >= 0x1C && val[k] <= 0x1F)) A_PYTHON(e, "un /DA raro");
	const char *tok[64];
	size_t largo[64];
	int vacio[64];
	int nt = 0;
	size_t i = 0;
	while (i < n)
	{
		while (i < n && (val[i] == ' ' || (val[i] >= 9 && val[i] <= 13))) i++;
		if (i >= n) break;
		size_t j = i;
		while (j < n && !(val[j] == ' ' || (val[j] >= 9 && val[j] <= 13))) j++;
		if (nt >= 64) A_PYTHON(e, "un /DA largo");
		tok[nt] = val + i;
		largo[nt] = j - i;
		vacio[nt] = 0;
		nt++;
		i = j;
	}
	snprintf(letra, tam_letra, "Helv");
	double tam = 12;
	int con_tf = 0;
	int ncol = 3;
	col[0] = col[1] = col[2] = col[3] = 0;
	for (int k = 0; k < nt; k++)
	{
		const char *s = vacio[k] ? "" : tok[k];
		size_t sn = vacio[k] ? 0 : largo[k];
		int pide = es(s, sn, "Tf") ? 2 : es(s, sn, "g") ? 1 : es(s, sn, "rg") ? 3 : es(s, sn, "k") ? 4 : 0;
		if (!pide) continue;
		if (k - pide < 0) A_PYTHON(e, "un /DA que Python leería dando la vuelta");
		if (pide == 2)
		{
			const char *f = vacio[k - 2] ? "" : tok[k - 2];
			size_t fn = vacio[k - 2] ? 0 : largo[k - 2];
			if (fn > 0) snprintf(letra, tam_letra, "%.*s", (int)(fn - 1), f + 1);
			else letra[0] = 0;
			if (vacio[k - 1] || float_py(tok[k - 1], largo[k - 1], &tam) != 1) A_PYTHON(e, "un tamaño de letra raro");
			con_tf = 1;
			vacio[k] = vacio[k - 1] = vacio[k - 2] = 1;
			continue;
		}
		double v[4];
		for (int q = 0; q < pide; q++)
		{
			int idx = k - pide + q;
			if (vacio[idx] || float_py(tok[idx], largo[idx], &v[q]) != 1) A_PYTHON(e, "un color de letra raro");
		}
		for (int q = 0; q < pide; q++) col[q] = v[q];
		ncol = pide;
		for (int q = 0; q <= pide; q++) vacio[k - q] = 1;
	}
	if (!con_tf || tam <= 0) snprintf(tam_txt, tam_tam, "12");
	else repr_float(tam, tam_txt, tam_tam);
	return ncol;
}

/* JM_expand_fname */
static const char *nombre_letra(const char *n)
{
	if (!*n) return "Helv";
	if (!strncmp(n, "Co", 2) || !strncmp(n, "co", 2)) return "Cour";
	if (!strncmp(n, "Ti", 2) || !strncmp(n, "ti", 2)) return "TiRo";
	if (!strncmp(n, "Sy", 2) || !strncmp(n, "sy", 2)) return "Symb";
	if (!strncmp(n, "Za", 2) || !strncmp(n, "za", 2)) return "ZaDb";
	return "Helv";
}

/* JM_make_annot_DA, con el tamaño ya escrito como lo escribe Python (los colores, con el %g de Python, que es el de C) */
static void poner_da(estado *e, pdf_annot *a, int ncol, const double col[4], const char *letra, const char *tam)
{
	char buf[256];
	if (ncol < 1) snprintf(buf, sizeof buf, "0 g /%s %s Tf", nombre_letra(letra), tam);
	else if (ncol == 1) snprintf(buf, sizeof buf, "%g g /%s %s Tf", col[0], nombre_letra(letra), tam);
	else if (ncol == 3) snprintf(buf, sizeof buf, "%g %g %g rg /%s %s Tf", col[0], col[1], col[2], nombre_letra(letra), tam);
	else snprintf(buf, sizeof buf, "%g %g %g %g k /%s %s Tf", col[0], col[1], col[2], col[3], nombre_letra(letra), tam);
	pdf_dict_put_text_string(e->ctx, pdf_annot_obj(e->ctx, a), PDF_NAME(DA), buf);
}

/* Annot.update() sin argumentos (como lo llama mesa_guardar.py), para las clases de la Mesa: resaltado, subrayado, tachado,
   nota, cuadro de texto y, desde la 0.61, lo escrito a mano (Ink: lo mismo que un resaltado; sus rayas y su giro no los
   tiene nunca, porque solo se actualiza la que se acaba de crear). Lo que PyMuPDF haría además (rayas, giros, rellenos de
   cuadros) va a Python */
static void actualizar(estado *e, pdf_annot *a)
{
	fz_context *ctx = e->ctx;
	enum pdf_annot_type t = pdf_annot_type(ctx, a);
	if (t != PDF_ANNOT_HIGHLIGHT && t != PDF_ANNOT_UNDERLINE && t != PDF_ANNOT_STRIKE_OUT && t != PDF_ANNOT_TEXT &&
	    t != PDF_ANNOT_FREE_TEXT && t != PDF_ANNOT_INK)
		A_PYTHON(e, "una anotación de una clase que no es de la Mesa");
	if (con_rayas(e, a)) A_PYTHON(e, "una anotación con rayas en el borde");
	char bm[128];
	int hay_bm = mezcla(e, a, bm, sizeof bm);
	double op = opacidad(e, a);
	int opa = (op >= 0 && op < 1) || (hay_bm && bm[0]);
	if (t == PDF_ANNOT_FREE_TEXT)
	{
		double col[4];
		char letra[64], tam_txt[64];
		int ncol = leer_da(e, a, col, letra, sizeof letra, tam_txt, sizeof tam_txt);
		poner_da(e, a, ncol, col, letra, tam_txt);
		actualizar_apariencia(e, a, op, NULL);
		fz_buffer *ap = leer_apariencia(e, a);
		if (!ap) A_PYTHON(e, "un cuadro de texto sin apariencia");
		fz_buffer *nuevo = NULL;
		fz_var(nuevo);
		fz_try(ctx)
		{
			unsigned char *d;
			size_t n = fz_buffer_storage(ctx, ap, &d);
			if (op >= 0 && op < 1 && !(n >= 5 && memcmp(d, "/H gs", 5) == 0))
			{
				nuevo = fz_new_buffer(ctx, n + 16);
				fz_append_string(ctx, nuevo, "/H gs\n");
				fz_append_data(ctx, nuevo, d, n);
				poner_apariencia(e, a, nuevo);
			}
		}
		fz_always(ctx)
		{
			fz_drop_buffer(ctx, nuevo);
			fz_drop_buffer(ctx, ap);
		}
		fz_catch(ctx)
			fz_rethrow(ctx);
		return;
	}
	actualizar_apariencia(e, a, op, hay_bm ? bm : NULL);
	fz_buffer *ap = leer_apariencia(e, a);
	if (!ap) A_PYTHON(e, "una anotación sin apariencia");
	fz_buffer *nuevo = NULL;
	fz_var(nuevo);
	fz_try(ctx)
	{
		if (opa)
		{
			unsigned char *d;
			size_t n = fz_buffer_storage(ctx, ap, &d);
			nuevo = fz_new_buffer(ctx, n + 32);
			fz_append_string(ctx, nuevo, "q\n/H gs\n");
			fz_append_data(ctx, nuevo, d, n);
			fz_append_string(ctx, nuevo, "\nQ\n");
			poner_apariencia(e, a, nuevo);
		}
		/* el giro de una nota o de un trazo (/Rotate de la propia anotación): PyMuPDF la gira; eso no se copia */
		if ((t == PDF_ANNOT_TEXT || t == PDF_ANNOT_INK) && pdf_dict_get(ctx, pdf_annot_obj(ctx, a), PDF_NAME(Rotate)))
			A_PYTHON(e, t == PDF_ANNOT_TEXT ? "una nota girada" : "un trazo girado");
	}
	fz_always(ctx)
	{
		fz_drop_buffer(ctx, nuevo);
		fz_drop_buffer(ctx, ap);
	}
	fz_catch(ctx)
		fz_rethrow(ctx);
}

/* Annot.set_info(content=…, title=…, creationDate=…) */
static void poner_info(estado *e, pdf_annot *a, const char *contenido, const char *titulo, const char *fecha)
{
	fz_context *ctx = e->ctx;
	int marca_de_autor = pdf_annot_has_author(ctx, a);
	if (contenido && *contenido) pdf_set_annot_contents(ctx, a, contenido);
	if (marca_de_autor)
	{
		if (titulo && *titulo) pdf_set_annot_author(ctx, a, titulo);
		if (fecha && *fecha) pdf_dict_put_text_string(ctx, pdf_annot_obj(ctx, a), PDF_NAME(CreationDate), fecha);
	}
}

/* Annot.set_rect(rect): girado con la página (JM_rotate_page_matrix); si MuPDF falla, se calla, como PyMuPDF */
static void poner_rect(estado *e, pdf_page *p, pdf_annot *a, double x0, double y0, double x1, double y1)
{
	fz_context *ctx = e->ctx;
	fz_rect r = fz_transform_rect(fz_make_rect((float)x0, (float)y0, (float)x1, (float)y1), matriz_giro(e, p));
	if (fz_is_empty_rect(r) || fz_is_infinite_rect(r)) A_PYTHON(e, "un recuadro vacío");
	fz_try(ctx)
		pdf_set_annot_rect(ctx, a, r);
	fz_catch(ctx)
		fz_ignore_error(ctx);
}

/* Pdf.zona: una línea de la Mesa (espacio del PDF) en las coordenadas de PyMuPDF; 0 si no vale */
static int zona(estado *e, pdf_page *p, const linea *l, fz_rect *z)
{
	if (!l->x.hay || !l->y.hay || !l->ancho.hay || !l->alto.hay || l->ancho.v <= 0 || l->alto.v <= 0) return 0;
	fz_rect r = fz_make_rect((float)l->x.v, (float)l->y.v, (float)(l->x.v + l->ancho.v), (float)(l->y.v + l->alto.v));
	r = fz_transform_rect(r, matriz_pagina(e, p));
	if (r.x1 < r.x0) { float t = r.x0; r.x0 = r.x1; r.x1 = t; }
	if (r.y1 < r.y0) { float t = r.y0; r.y0 = r.y1; r.y1 = t; }
	*z = r;
	return 1;
}

static double ancho_de(fz_rect r) { double w = (double)r.x1 - (double)r.x0; return w > 0 ? w : 0; }
static double alto_de(fz_rect r) { double h = (double)r.y1 - (double)r.y0; return h > 0 ? h : 0; }

/* Page._add_text_marker: un resaltado, subrayado o tachado con sus recuadros, con la página sin girar mientras */
static pdf_annot *crear_marcador(estado *e, pdf_page *p, enum pdf_annot_type t, const fz_rect *zonas, size_t n)
{
	fz_context *ctx = e->ctx;
	int giro = giro_pagina(e, p);
	pdf_annot *a = NULL;
	fz_var(a);
	if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), 0);
	fz_try(ctx)
	{
		a = pdf_create_annot(ctx, p, t);
		for (size_t k = 0; k < n; k++)
			pdf_add_annot_quad_point(ctx, a, fz_quad_from_rect(zonas[k]));
		pdf_update_annot(ctx, a);
		poner_id_inicial(e, p, a);
	}
	fz_always(ctx)
	{
		if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), giro);
	}
	fz_catch(ctx)
	{
		pdf_drop_annot(ctx, a);
		fz_rethrow(ctx);
	}
	return a;
}

/* get_text_length(texto, "helv", tam) → util_measure_string, con su rareza: tras cada letra de varios bytes en UTF-8 se salta
   tantos caracteres como bytes tenía (pos cuenta caracteres de Python y fz_chartorune devuelve bytes) */
static double largo_texto(estado *e, fz_font *letra, const char *s, size_t n, double tam)
{
	fz_context *ctx = e->ctx;
	int *cps = reservar(e->m, (n + 1) * sizeof(int));
	if (!cps) A_PYTHON(e, "sin memoria");
	size_t m = 0, i = 0;
	while (i < n) { int cp; i += utf8_siguiente((const unsigned char *)s + i, n - i, &cp); cps[m++] = cp; }
	double w = 0;
	size_t pos = 0;
	while (pos < m)
	{
		int c = cps[pos];
		pos += (size_t)utf8_largo(c);
		int x = fz_windows_1252_from_unicode(c);
		if (x < 0) x = 0xB7;
		int g = fz_encode_character(ctx, letra, x);
		w += (double)fz_advance_glyph(ctx, letra, g, 0);
	}
	return w * tam;
}

/* Pdf.cuadro → Page.add_freetext_annot(zona, texto, fontsize=tam, fontname="helv", text_color=tinta, fill_color=None,
   border_width=0): sin fondo ni borde; si el texto no cabe, crece hacia abajo */
static pdf_annot *crear_cuadro(estado *e, pdf_page *p, fz_rect z, const char *texto, size_t texto_n, quizas tamano,
                               const double tinta[3])
{
	fz_context *ctx = e->ctx;
	/* tamano = numero(marca["tamano"]) or 12; tam = tamano si 4 <= tamano <= 96, si no 12 (en Python, el int 12) */
	int entero = 1;
	double tam = 12;
	if (tamano.hay && tamano.v != 0 && tamano.v >= 4 && tamano.v <= 96) { tam = tamano.v; entero = 0; }
	double ancho = ancho_de(z) - 4;
	if (ancho < 10) ancho = 10;
	long lineas = 0;
	const char *t = texto_n ? texto : " ";
	size_t tn = texto_n ? texto_n : 1;
	fz_font *letra = fz_new_base14_font(ctx, "Helvetica");
	fz_try(ctx)
	{
		size_t ini = 0;
		for (;;)
		{
			const char *salto = memchr(t + ini, '\n', tn - ini);
			size_t fin = salto ? (size_t)(salto - t) : tn;
			double largo = fin > ini ? largo_texto(e, letra, t + ini, fin - ini, tam) : 0;
			double l = ceil(largo / (ancho * 0.92));
			lineas += l > 1 ? (long)l : 1;
			if (!salto) break;
			ini = fin + 1;
		}
	}
	fz_always(ctx)
		fz_drop_font(ctx, letra);
	fz_catch(ctx)
		fz_rethrow(ctx);
	double alto = (double)lineas * tam * 1.25 + 6;
	double x0 = z.x0, y0 = z.y0, x1 = z.x1, y1 = z.y1;
	if (alto_de(z) < alto) y1 = y0 + alto;
	char tam_txt[64];
	if (entero) snprintf(tam_txt, sizeof tam_txt, "12");
	else repr_float(tam, tam_txt, sizeof tam_txt);

	int giro = giro_pagina(e, p);
	pdf_annot *a = NULL;
	fz_var(a);
	if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), 0);
	fz_try(ctx)
	{
		fz_rect r = fz_make_rect((float)x0, (float)y0, (float)x1, (float)y1);
		if (fz_is_infinite_rect(r) || fz_is_empty_rect(r)) A_PYTHON(e, "un cuadro de texto vacío");
		a = pdf_create_annot(ctx, p, PDF_ANNOT_FREE_TEXT);
		pdf_set_annot_contents(ctx, a, texto_n ? texto : "");
		pdf_set_annot_rect(ctx, a, r);
		pdf_set_annot_quadding(ctx, a, 0);
		pdf_set_annot_border_width(ctx, a, 0);
		pdf_set_annot_opacity(ctx, a, 1);
		double col[4] = { tinta[0], tinta[1], tinta[2], 0 };
		poner_da(e, a, 3, col, "helv", tam_txt);
		pdf_update_annot(ctx, a);
		poner_id_inicial(e, p, a);
	}
	fz_always(ctx)
	{
		if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), giro);
	}
	fz_catch(ctx)
	{
		pdf_drop_annot(ctx, a);
		fz_rethrow(ctx);
	}
	return a;
}

/* Pdf.nota: la nota de 20 × 20 con su esquina de arriba a la izquierda en (x, y + alto). PyMuPDF la hace de su tamaño de
   siempre y la Mesa la deja en 20 × 20. NULL si a la línea le falta el sitio */
static pdf_annot *crear_nota(estado *e, pdf_page *p, const linea *l, const double tinta[3])
{
	fz_context *ctx = e->ctx;
	if (!l->x.hay || !l->y.hay) return NULL;
	double alto = l->alto.hay ? l->alto.v : 0;
	fz_point pt = fz_transform_point(fz_make_point((float)l->x.v, (float)(l->y.v + alto)), matriz_pagina(e, p));
	int giro = giro_pagina(e, p);
	pdf_annot *a = NULL;
	fz_var(a);
	if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), 0);
	fz_try(ctx)
	{
		a = pdf_create_annot(ctx, p, PDF_ANNOT_TEXT);
		fz_rect r0 = pdf_annot_rect(ctx, a);
		fz_rect r = fz_make_rect(pt.x, pt.y, (float)(((double)pt.x + (double)r0.x1) - (double)r0.x0),
		                         (float)(((double)pt.y + (double)r0.y1) - (double)r0.y0));
		pdf_set_annot_rect(ctx, a, r);
		pdf_set_annot_contents(ctx, a, "");
		pdf_set_annot_icon_name(ctx, a, "Comment");
		pdf_update_annot(ctx, a);
		poner_id_inicial(e, p, a);
	}
	fz_always(ctx)
	{
		if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), giro);
	}
	fz_catch(ctx)
	{
		pdf_drop_annot(ctx, a);
		fz_rethrow(ctx);
	}
	fz_try(ctx)
	{
		poner_rect(e, p, a, (double)pt.x, (double)pt.y, (double)pt.x + LADO_NOTA, (double)pt.y + LADO_NOTA);
		char c[200];
		colores_pdf(ctx, tinta, c, sizeof c);
		poner_clave(e, pdf_to_num(ctx, pdf_annot_obj(ctx, a)), "C", c);
	}
	fz_catch(ctx)
	{
		pdf_drop_annot(ctx, a);
		fz_rethrow(ctx);
	}
	return a;
}

/* JM_get_border_style: el estilo del borde por su primera letra (S si no hay o no se conoce) */
static pdf_obj *estilo_borde(const char *s)
{
	switch (s[0])
	{
	case 'b': case 'B': return PDF_NAME(B);
	case 'd': case 'D': return PDF_NAME(D);
	case 'i': case 'I': return PDF_NAME(I);
	case 'u': case 'U': return PDF_NAME(U);
	default: return PDF_NAME(S);
	}
}

/* Annot.set_border(width=grosor) → JM_annot_set_border: lo que tenía (JM_annot_border: las rayas de /Border, si tiene cuatro
   partes, y las de /BS /D, por ese orden; el estilo de /BS /S y las nubes de /BE /I), fuera /BS, /BE y /Border, y otra vez
   /BS con las rayas (/D), el grosor (/W) y el estilo (/S, o /D si hay rayas) y, si las había, las nubes */
static void poner_grosor(estado *e, pdf_annot *a, double grosor)
{
	fz_context *ctx = e->ctx;
	pdf_obj *obj = pdf_annot_obj(ctx, a);
	pdf_obj *borde = pdf_dict_get(ctx, obj, PDF_NAME(Border));
	pdf_obj *d1 = pdf_is_array(ctx, borde) && pdf_array_len(ctx, borde) == 4 ? pdf_array_get(ctx, borde, 3) : NULL;
	pdf_obj *bs = pdf_dict_get(ctx, obj, PDF_NAME(BS));
	pdf_obj *d2 = bs ? pdf_dict_get(ctx, bs, PDF_NAME(D)) : NULL;
	int n1 = pdf_array_len(ctx, d1), n2 = pdf_array_len(ctx, d2);
	int *rayas = reservar(e->m, ((size_t)n1 + (size_t)n2 + 1) * sizeof(int));
	if (!rayas) A_PYTHON(e, "sin memoria");
	int nr = 0;
	for (int i = 0; i < n1; i++) rayas[nr++] = pdf_to_int(ctx, pdf_array_get(ctx, d1, i));
	for (int i = 0; i < n2; i++) rayas[nr++] = pdf_to_int(ctx, pdf_array_get(ctx, d2, i));
	char estilo[2] = "";
	if (bs) estilo[0] = pdf_to_name(ctx, pdf_dict_get(ctx, bs, PDF_NAME(S)))[0];
	pdf_obj *be = pdf_dict_get(ctx, obj, PDF_NAME(BE));
	int nubes = be ? pdf_to_int(ctx, pdf_dict_get(ctx, be, PDF_NAME(I))) : -1;

	pdf_dict_del(ctx, obj, PDF_NAME(BS));
	pdf_dict_del(ctx, obj, PDF_NAME(BE));
	pdf_dict_del(ctx, obj, PDF_NAME(Border));
	if (nr > 0)
	{
		pdf_obj *d = pdf_new_array(ctx, e->pdf, nr);
		fz_try(ctx)
		{
			for (int i = 0; i < nr; i++) pdf_array_push_int(ctx, d, rayas[i]);
			pdf_dict_putl(ctx, obj, d, PDF_NAME(BS), PDF_NAME(D), NULL);
		}
		fz_always(ctx)
			pdf_drop_obj(ctx, d);
		fz_catch(ctx)
			fz_rethrow(ctx);
	}
	pdf_dict_putl_drop(ctx, obj, pdf_new_real(ctx, (float)grosor), PDF_NAME(BS), PDF_NAME(W), NULL);
	pdf_dict_putl(ctx, obj, nr > 0 ? PDF_NAME(D) : estilo_borde(estilo), PDF_NAME(BS), PDF_NAME(S), NULL);
	if (nubes > 0)
	{
		pdf_dict_put_dict(ctx, obj, PDF_NAME(BE), 2);
		pdf_obj *o = pdf_dict_get(ctx, obj, PDF_NAME(BE));
		pdf_dict_put(ctx, o, PDF_NAME(S), PDF_NAME(C));
		pdf_dict_put_int(ctx, o, PDF_NAME(I), nubes);
	}
}

/* Pdf.trazo (0.61): lo escrito a mano. Cada punto, Point(x, y) * page.transformation_matrix (la matriz de los recuadros de
   las otras marcas, con la página como esté); después Page.add_ink_annot: la página sin girar mientras, y en _add_ink_annot
   la /InkList con cada punto pasado por la inversa de pdf_page_transform, pdf_update_annot y el /NM «fitz-A<n>»; y, con la
   página otra vez con su giro, set_border(width=grosor), set_colors(stroke=tinta) y set_opacity(opacidad) */
static pdf_annot *crear_trazo(estado *e, pdf_page *p, const marca *m, const double tinta[3])
{
	fz_context *ctx = e->ctx;
	const nodo *trazos = m->trazos;
	size_t total = 0;
	for (size_t i = 0; i < trazos->n; i++) total += trazos->hijos[i]->n;
	fz_point *pts = reservar(e->m, (total + 1) * sizeof(fz_point));
	if (!pts) A_PYTHON(e, "sin memoria");
	fz_matrix mp = matriz_pagina(e, p);
	size_t q = 0;
	for (size_t i = 0; i < trazos->n; i++)
		for (size_t j = 0; j < trazos->hijos[i]->n; j++)
		{
			const nodo *pt = trazos->hijos[i]->hijos[j];
			double x = 0, y = 0;
			numero_trazo(pt->hijos[0], &x);
			numero_trazo(pt->hijos[1], &y);
			pts[q++] = fz_transform_point(fz_make_point((float)x, (float)y), mp);
		}

	int giro = giro_pagina(e, p);
	pdf_annot *a = NULL;
	pdf_obj *lista = NULL, *trazo = NULL;
	fz_var(a);
	fz_var(lista);
	fz_var(trazo);
	if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), 0);
	fz_try(ctx)
	{
		fz_rect caja;
		fz_matrix ctm;
		pdf_page_transform(ctx, p, &caja, &ctm);
		fz_matrix inv = fz_invert_matrix(ctm);
		a = pdf_create_annot(ctx, p, PDF_ANNOT_INK);
		pdf_obj *obj = pdf_annot_obj(ctx, a);
		lista = pdf_new_array(ctx, e->pdf, (int)trazos->n);
		q = 0;
		for (size_t i = 0; i < trazos->n; i++)
		{
			size_t n1 = trazos->hijos[i]->n;
			trazo = pdf_new_array(ctx, e->pdf, (int)(2 * n1));
			for (size_t j = 0; j < n1; j++)
			{
				fz_point r = fz_transform_point(pts[q++], inv);
				pdf_array_push_real(ctx, trazo, r.x);
				pdf_array_push_real(ctx, trazo, r.y);
			}
			pdf_array_push(ctx, lista, trazo);
			pdf_drop_obj(ctx, trazo);
			trazo = NULL;
		}
		pdf_dict_put(ctx, obj, PDF_NAME(InkList), lista);
		pdf_update_annot(ctx, a);
		poner_id_inicial(e, p, a);
	}
	fz_always(ctx)
	{
		pdf_drop_obj(ctx, trazo);
		pdf_drop_obj(ctx, lista);
		if (giro) pdf_dict_put_int(ctx, p->obj, PDF_NAME(Rotate), giro);
	}
	fz_catch(ctx)
	{
		pdf_drop_annot(ctx, a);
		fz_rethrow(ctx);
	}
	fz_try(ctx)
	{
		poner_grosor(e, a, m->grosor);
		char c[200];
		colores_pdf(ctx, tinta, c, sizeof c);
		poner_clave(e, pdf_to_num(ctx, pdf_annot_obj(ctx, a)), "C", c);
		pdf_set_annot_opacity(ctx, a, (float)m->opacidad);
	}
	fz_catch(ctx)
	{
		pdf_drop_annot(ctx, a);
		fz_rethrow(ctx);
	}
	return a;
}

/* int(numero(linea["pagina"]) or 0) - 1 */
static long pagina_de(const linea *l)
{
	if (!l->pagina.hay || l->pagina.v == 0) return -1;
	return (long)trunc(l->pagina.v) - 1;
}

static int propio(const marca *m)
{
	return es(m->tipo, m->tipo_n, "resaltado") || es(m->tipo, m->tipo_n, "subrayado") || es(m->tipo, m->tipo_n, "tachado") ||
		es(m->tipo, m->tipo_n, "mensaje") || es(m->tipo, m->tipo_n, "texto") || es(m->tipo, m->tipo_n, "nota") ||
		es(m->tipo, m->tipo_n, "trazo");
}

/* Pdf.poner: las anotaciones que se han hecho (o cambiado) para una marca */
static int poner(estado *e, const marca *m)
{
	fz_context *ctx = e->ctx;
	if (m->id_n == 0) return 0;
	int nota = es(m->tipo, m->tipo_n, "nota");
	int trazo = es(m->tipo, m->tipo_n, "trazo");
	char *comentario = copiar_texto(e, m->comentario, m->comentario_n);
	if (!propio(m) || (nota && buscar(e, m->id, m->id_n).n > 0))
	{
		sitios s = buscar(e, m->id, m->id_n);
		if (!propio(m))
		{
			if (s.n == 0) return 0;
			A_PYTHON(e, "una marca de otro programa");
		}
		int hechas = 0;
		for (size_t k = 0; k < s.n; k++)
		{
			pdf_page *p = cargar_pagina(e, s.s[k].pno);
			fz_try(ctx)
			{
				pdf_annot *a = anotacion(e, p, s.s[k].xref);
				if (pdf_annot_type(ctx, a) != PDF_ANNOT_TEXT) A_PYTHON(e, "una nota que no es una nota");
				poner_info(e, a, comentario, NULL, NULL);
				const linea *l = NULL;
				for (size_t j = 0; j < m->n_lineas && !l; j++)
					if (pagina_de(&m->lineas[j]) == s.s[k].pno) l = &m->lineas[j];
				fz_rect z;
				if (l && zona(e, p, l, &z) && ancho_de(z) > 1 && alto_de(z) > 1)
					poner_rect(e, p, a, z.x0, z.y0, z.x1, z.y1);
				actualizar(e, a);
				hechas++;
			}
			fz_always(ctx)
				soltar_pagina(e, p);
			fz_catch(ctx)
				fz_rethrow(ctx);
		}
		return hechas;
	}

	datos_antes antes = quitar(e, m->id, m->id_n);
	int hechas = 0;
	long ultima = -1;
	for (;;)
	{
		/* la siguiente página con líneas (for k in sorted(por_pagina)) */
		long k = -1;
		for (size_t j = 0; j < m->n_lineas; j++)
		{
			long pj = pagina_de(&m->lineas[j]);
			if (pj > ultima && pj >= 0 && pj < e->paginas && (k < 0 || pj < k)) k = pj;
		}
		if (k < 0) break;
		ultima = k;
		size_t nl = 0;
		for (size_t j = 0; j < m->n_lineas; j++) if (pagina_de(&m->lineas[j]) == k) nl++;
		const linea **suyas = reservar(e->m, (nl + 1) * sizeof(linea *));
		fz_rect *zonas = reservar(e->m, (nl + 1) * sizeof(fz_rect));
		if (!suyas || !zonas) A_PYTHON(e, "sin memoria");
		nl = 0;
		for (size_t j = 0; j < m->n_lineas; j++) if (pagina_de(&m->lineas[j]) == k) suyas[nl++] = &m->lineas[j];

		pdf_page *p = cargar_pagina(e, (int)k);
		pdf_annot *a = NULL;
		int hecha = 0;
		cadena nm = { 0 };
		fz_var(a);
		fz_var(hecha);
		fz_try(ctx)
		{
			double c[3];
			if (nota)
			{
				leer_color(m->color, AMARILLO, c);
				a = crear_nota(e, p, suyas[0], c);
			}
			else if (trazo)
			{
				/* solo la página de la línea: un trazo recto tiene un recuadro sin ancho o sin alto */
				leer_color(m->color, TINTA, c);
				a = crear_trazo(e, p, m, c);
			}
			else
			{
				size_t nz = 0;
				for (size_t j = 0; j < nl; j++) if (zona(e, p, suyas[j], &zonas[nz])) nz++;
				if (nz)
				{
					if (es(m->tipo, m->tipo_n, "texto"))
					{
						leer_color(m->color, TINTA, c);
						a = crear_cuadro(e, p, zonas[0], m->texto, m->texto_n, m->tamano, c);
					}
					else
					{
						char col[200];
						enum pdf_annot_type t = es(m->tipo, m->tipo_n, "tachado") ? PDF_ANNOT_STRIKE_OUT :
							es(m->tipo, m->tipo_n, "subrayado") ? PDF_ANNOT_UNDERLINE : PDF_ANNOT_HIGHLIGHT;
						a = crear_marcador(e, p, t, zonas, nz);
						if (t == PDF_ANNOT_STRIKE_OUT) leer_color(m->color, ROJO, c);
						else if (es(m->tipo, m->tipo_n, "mensaje")) { c[0] = MAGENTA[0]; c[1] = MAGENTA[1]; c[2] = MAGENTA[2]; }
						else leer_color(m->color, AMARILLO, c);
						colores_pdf(ctx, c, col, sizeof col);
						poner_clave(e, pdf_to_num(ctx, pdf_annot_obj(ctx, a)), "C", col);
						if (t == PDF_ANNOT_HIGHLIGHT) pdf_set_annot_opacity(ctx, a, (float)OPACIDAD);
					}
				}
			}
			if (a)
			{
				const char *contenido = es(m->tipo, m->tipo_n, "texto") ? copiar_texto(e, m->texto, m->texto_n) : comentario;
				poner_info(e, a, contenido, antes.titulo, antes.fecha);
				actualizar(e, a);
				texto_pdf(m->id, m->id_n, &nm);
				if (nm.sin_memoria) A_PYTHON(e, "sin memoria");
				poner_clave(e, pdf_to_num(ctx, pdf_annot_obj(ctx, a)), "NM", nm.s);
				hechas++;
				hecha = 1;
			}
		}
		fz_always(ctx)
		{
			free(nm.s);
			pdf_drop_annot(ctx, a);
			soltar_pagina(e, p);
		}
		fz_catch(ctx)
			fz_rethrow(ctx);
		/* un cuadro, una nota o lo escrito a mano van en una sola página */
		if (hecha && (es(m->tipo, m->tipo_n, "texto") || nota || trazo)) break;
	}
	return hechas;
}

/* ------------------------------------------------------------------------------------------------------------------------
 * Guardar (Document.saveIncr y, si no se puede, Document.save entero en un temporal comprobado)
 * ------------------------------------------------------------------------------------------------------------------------ */

/* Lo que hace Document.save antes de llamar a MuPDF: resynth_required = 0, JM_embedded_clean y JM_ensure_identity */
static void antes_de_guardar(estado *e)
{
	fz_context *ctx = e->ctx;
	e->pdf->resynth_required = 0;
	pdf_obj *raiz = pdf_dict_get(ctx, pdf_trailer(ctx, e->pdf), PDF_NAME(Root));
	pdf_obj *col = pdf_dict_get(ctx, raiz, PDF_NAME(Collection));
	if (col && pdf_dict_len(ctx, col) == 0) pdf_dict_del(ctx, raiz, PDF_NAME(Collection));
	if (pdf_dict_getl(ctx, raiz, PDF_NAME(Names), PDF_NAME(EmbeddedFiles), PDF_NAME(Names), NULL))
		pdf_dict_put_name(ctx, raiz, PDF_NAME(PageMode), "UseAttachments");
	if (!pdf_dict_get(ctx, pdf_trailer(ctx, e->pdf), PDF_NAME(ID)))
	{
		/* PyMuPDF pasa los 16 bytes al azar como un str de Python (cada byte, un carácter), que llega a MuPDF en UTF-8 y
		   cortado a 16 bytes: así quedan también aquí */
		uint8_t azar[16];
		fz_memrnd(ctx, azar, 16);
		char id[48];
		size_t n = 0;
		for (int k = 0; k < 16 && n < 16; k++)
		{
			if (azar[k] < 0x80) id[n++] = (char)azar[k];
			else
			{
				id[n++] = (char)(0xC0 | (azar[k] >> 6));
				if (n < 16) id[n++] = (char)(0x80 | (azar[k] & 0x3F));
			}
		}
		pdf_obj *arr = pdf_dict_put_array(ctx, pdf_trailer(ctx, e->pdf), PDF_NAME(ID), 2);
		pdf_array_push_string(ctx, arr, id, n);
		pdf_array_push_string(ctx, arr, id, n);
	}
}

static void opciones(pdf_write_options *o, int incremental)
{
	*o = pdf_default_write_options;
	o->do_incremental = incremental;
	o->do_ascii = 0;
	o->do_compress = incremental ? 0 : 1;
	o->do_compress_images = 0;
	o->do_compress_fonts = 0;
	o->do_decompress = 0;
	o->do_garbage = incremental ? 0 : 1;
	o->do_pretty = 0;
	o->do_linear = 0;
	o->do_clean = 0;
	o->do_sanitize = 0;
	o->dont_regenerate_id = 0;
	o->do_appearance = 0;
	o->do_encrypt = incremental ? PDF_ENCRYPT_KEEP : 1;
	o->permissions = 4095;
	o->opwd_utf8[0] = 0;
	o->upwd_utf8[0] = 0;
	o->do_preserve_metadata = 1;
	o->do_use_objstms = 0;
	o->compression_effort = 0;
}

static int copiar_fichero(const char *de, const char *a)
{
	int f = open(de, O_RDONLY);
	if (f < 0) return -1;
	int g = open(a, O_WRONLY | O_CREAT | O_TRUNC, 0644);
	if (g < 0) { close(f); return -1; }
	char buf[65536];
	ssize_t n;
	int bien = 0;
	while ((n = read(f, buf, sizeof buf)) > 0)
		if (write(g, buf, (size_t)n) != n) { bien = -1; break; }
	if (n < 0) bien = -1;
	close(f);
	if (close(g) != 0) bien = -1;
	return bien;
}

/* ------------------------------------------------------------------------------------------------------------------------
 * La respuesta (json.dumps(..., ensure_ascii=False))
 * ------------------------------------------------------------------------------------------------------------------------ */

static void json_texto(cadena *c, const char *s)
{
	c_byte(c, '"');
	for (const unsigned char *p = (const unsigned char *)s; *p; p++)
	{
		unsigned ch = *p;
		if (ch == '"') c_texto(c, "\\\"");
		else if (ch == '\\') c_texto(c, "\\\\");
		else if (ch == '\n') c_texto(c, "\\n");
		else if (ch == '\r') c_texto(c, "\\r");
		else if (ch == '\t') c_texto(c, "\\t");
		else if (ch == '\b') c_texto(c, "\\b");
		else if (ch == '\f') c_texto(c, "\\f");
		else if (ch < 0x20) c_printf(c, "\\u%04x", ch);
		else c_byte(c, (char)ch);
	}
	c_byte(c, '"');
}

static char *respuesta_fallo(const char *codigo, const char *error)
{
	cadena c = { 0 }, limpio = { 0 };
	c_texto(&c, "{\"ok\": false, \"codigo\": ");
	json_texto(&c, codigo);
	c_texto(&c, ", \"error\": ");
	/* el mensaje, en UTF-8 válido (los de MuPDF podrían no serlo) */
	const unsigned char *u = (const unsigned char *)error;
	size_t n = strlen(error);
	if (utf8_valido(u, n)) c_texto(&limpio, error);
	else for (size_t k = 0; k < n; k++) c_byte(&limpio, u[k] < 0x80 ? (char)u[k] : '?');
	json_texto(&c, limpio.s ? limpio.s : "");
	free(limpio.s);
	c_byte(&c, '}');
	if (c.sin_memoria) { free(c.s); return NULL; }
	return c.s;
}

static char *respuesta_bien(int incremental, int puestas, int quitadas)
{
	cadena c = { 0 };
	c_printf(&c, "{\"ok\": true, \"incremental\": %s, \"puestas\": %d, \"quitadas\": %d}", incremental ? "true" : "false",
	         puestas, quitadas);
	if (c.sin_memoria) { free(c.s); return NULL; }
	return c.s;
}

static char *a_python(const char *motivo)
{
	char buf[320];
	snprintf(buf, sizeof buf, "Esto lo guarda mesa_guardar.py (%s).", motivo);
	return respuesta_fallo("usar-python", buf);
}

/* ------------------------------------------------------------------------------------------------------------------------
 * El encargo entero (main de mesa_guardar.py)
 * ------------------------------------------------------------------------------------------------------------------------ */

const char *tcee_guardar_version_mupdf(void) { return FZ_VERSION; }

static int termina_en_pdf(const char *s, size_t n)
{
	if (n < 4) return 0;
	const char *f = s + n - 4;
	return f[0] == '.' && (f[1] == 'p' || f[1] == 'P') && (f[2] == 'd' || f[2] == 'D') && (f[3] == 'f' || f[3] == 'F');
}

/* Las fases, para saber qué contestar si MuPDF falla */
enum { F_ARRANCAR, F_ABRIR, F_LEER, F_MARCAS, F_GUARDAR, F_HECHO, F_NADA, F_PROTEGIDO };

char *tcee_guardar(const char *texto, size_t largo)
{
	monton m = { 0 };
	char *res = NULL;
	const unsigned char *u = (const unsigned char *)texto;

	/* json.load con el fichero abierto como UTF-8 */
	if (!utf8_valido(u, largo)) return respuesta_fallo("encargo", "No se puede leer el encargo: no está en UTF-8");
	if (largo >= 3 && u[0] == 0xEF && u[1] == 0xBB && u[2] == 0xBF)
		return respuesta_fallo("encargo", "No se puede leer el encargo: empieza con la marca de UTF-8 (BOM)");
	lector l = { u, largo, 0, 0, "", 0, &m };
	nodo *raiz = j_valor(&l);
	if (!l.fallo) { j_blancos(&l); if (l.i < l.n) j_fallo(&l, "sobra algo detrás"); }
	if (l.fallo || m.sin_memoria)
	{
		char buf[220];
		snprintf(buf, sizeof buf, "No se puede leer el encargo: %s", m.sin_memoria ? "sin memoria" : l.mensaje);
		soltar_monton(&m);
		return respuesta_fallo("encargo", buf);
	}
	/* los trazos a mano, antes que nada (como mesa_guardar.py tras json.load): si uno está mal, «trazo», sin abrir el PDF */
	char mensaje_trazo[320];
	if (revisar_trazos(raiz, mensaje_trazo, sizeof mensaje_trazo))
	{
		soltar_monton(&m);
		return respuesta_fallo("trazo", mensaje_trazo);
	}
	encargo enc = { 0 };
	const char *motivo = NULL;
	if (!leer_encargo(raiz, &enc, &m, &motivo))
	{
		res = a_python(motivo ? motivo : "sin memoria");
		soltar_monton(&m);
		return res;
	}

	/* la ruta: ruta.lower().endswith(".pdf") y os.path.isfile(ruta) */
	char *ruta = reservar(&m, enc.pdf_n + 1);
	if (!ruta) { soltar_monton(&m); return respuesta_fallo("encargo", "sin memoria"); }
	if (enc.pdf_n) memcpy(ruta, enc.pdf, enc.pdf_n);
	struct stat st;
	if (!termina_en_pdf(ruta, enc.pdf_n) || stat(ruta, &st) != 0 || !S_ISREG(st.st_mode))
	{
		cadena c = { 0 };
		c_printf(&c, "No encuentro el PDF: %s", ruta);
		res = respuesta_fallo("ruta", c.s ? c.s : "No encuentro el PDF");
		free(c.s);
		soltar_monton(&m);
		return res;
	}

	fz_context *ctx = fz_new_context(NULL, NULL, FZ_STORE_DEFAULT);
	if (!ctx) { soltar_monton(&m); return a_python("MuPDF no arranca: ¿otra versión de la biblioteca?"); }
	fz_document *doc = NULL;
	fz_outline *indice = NULL;
	estado e;
	memset(&e, 0, sizeof e);
	e.ctx = ctx;
	e.m = &m;
	int puestas = 0, quitadas = 0, incremental = 1, fase = F_ARRANCAR;
	char error[400] = "";
	fz_var(doc);
	fz_var(indice);
	fz_var(fase);
	fz_var(puestas);
	fz_var(quitadas);
	fz_var(incremental);
	fz_try(ctx)
	{
		fz_register_document_handlers(ctx);
		fase = F_ABRIR;                      /* pymupdf.open */
		doc = fz_open_document(ctx, ruta);
		fase = F_LEER;
		e.doc = doc;
		e.pdf = pdf_specifics(ctx, doc);
		if (!e.pdf) A_PYTHON(&e, "no es un PDF para MuPDF");
		if (fz_needs_password(ctx, doc))
		{
			fase = F_PROTEGIDO;
			fz_throw(ctx, FZ_ERROR_ARGUMENT, "protegido");
		}
		/* Document.init_doc: el índice y los datos del documento (los leen al abrir; los fallos se callan) */
		fz_try(ctx)
			indice = fz_load_outline(ctx, doc);
		fz_catch(ctx)
			fz_ignore_error(ctx);
		static const char *claves[] = { "format", "info:Title", "info:Author", "info:Subject", "info:Keywords",
			"info:Creator", "info:Producer", "info:CreationDate", "info:ModDate", "info:Trapped", "encryption",
			"encryption" };
		for (size_t k = 0; k < sizeof claves / sizeof claves[0]; k++)
		{
			char buf[256];
			fz_try(ctx)
				fz_lookup_metadata(ctx, doc, claves[k], buf, sizeof buf);
			fz_catch(ctx)
				fz_ignore_error(ctx);
		}
		e.paginas = fz_count_pages(ctx, doc);

		fase = F_MARCAS;
		for (size_t k = 0; k < enc.n_quitar; k++)
			if (buscar(&e, enc.quitar[k], enc.quitar_n[k]).n)
			{
				quitar(&e, enc.quitar[k], enc.quitar_n[k]);
				quitadas++;
			}
		for (size_t k = 0; k < enc.n_poner; k++)
			if (poner(&e, &enc.poner[k])) puestas++;

		if (puestas || quitadas)
		{
			if (e.paginas < 1) A_PYTHON(&e, "un PDF sin páginas");
			pdf_write_options o;
			if (pdf_can_be_saved_incrementally(ctx, e.pdf))
			{
				fase = F_GUARDAR;
				opciones(&o, 1);
				antes_de_guardar(&e);
				pdf_save_document(ctx, e.pdf, ruta, &o);
			}
			else
			{
				fase = F_GUARDAR;
				incremental = 0;
				const char *dir = getenv("TMPDIR");
				char temporal[1024];
				size_t ld = dir ? strlen(dir) : 0;
				snprintf(temporal, sizeof temporal, "%s%stcee-mesa-XXXXXX.pdf", ld ? dir : "/tmp",
				         ld && dir[ld - 1] == '/' ? "" : "/");
				int fd = mkstemps(temporal, 4);
				if (fd < 0) fz_throw(ctx, FZ_ERROR_SYSTEM, "no se pudo crear el temporal: %s", strerror(errno));
				close(fd);
				fz_document *comprobado = NULL;
				fz_var(comprobado);
				fz_try(ctx)
				{
					opciones(&o, 0);
					antes_de_guardar(&e);
					pdf_save_document(ctx, e.pdf, temporal, &o);
					comprobado = fz_open_document(ctx, temporal);
					if (fz_count_pages(ctx, comprobado) != e.paginas)
						fz_throw(ctx, FZ_ERROR_FORMAT, "el PDF guardado no tiene las mismas páginas");
					fz_drop_document(ctx, comprobado);
					comprobado = NULL;
					fz_drop_outline(ctx, indice);
					indice = NULL;
					fz_drop_document(ctx, doc);
					doc = NULL;
					e.doc = NULL;
					e.pdf = NULL;
					if (rename(temporal, ruta) != 0)
					{
						if (copiar_fichero(temporal, ruta) != 0)
							fz_throw(ctx, FZ_ERROR_SYSTEM, "no se pudo poner el PDF guardado en su sitio");
					}
				}
				fz_always(ctx)
				{
					fz_drop_document(ctx, comprobado);
					unlink(temporal);
				}
				fz_catch(ctx)
					fz_rethrow(ctx);
			}
			fase = F_HECHO;
		}
		else fase = F_NADA;
	}
	fz_catch(ctx)
	{
		if (e.motivo[0]) res = a_python(e.motivo);
		else if (fase == F_ABRIR)
		{
			snprintf(error, sizeof error, "No se puede abrir el PDF: %s", fz_caught_message(ctx));
			res = respuesta_fallo("pdf", error);
		}
		else if (fase == F_PROTEGIDO)
			res = respuesta_fallo("protegido", "El PDF pide contraseña: la Mesa no puede guardar en él.");
		else if (fase == F_GUARDAR)
		{
			snprintf(error, sizeof error, "No se ha podido guardar en el PDF: %s", fz_caught_message(ctx));
			res = respuesta_fallo("guardar", error);
		}
		else
		{
			snprintf(error, sizeof error, "MuPDF: %.150s", fz_caught_message(ctx));
			res = a_python(error);
		}
		fz_ignore_error(ctx);
	}
	if (!res) res = fase == F_NADA ? respuesta_bien(1, 0, 0) : respuesta_bien(incremental, puestas, quitadas);
	fz_drop_outline(ctx, indice);
	fz_drop_document(ctx, doc);
	fz_drop_context(ctx);
	soltar_monton(&m);
	return res;
}
