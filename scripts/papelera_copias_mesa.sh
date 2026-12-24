#!/bin/bash
# Las copias de prueba que hacía ⌘S en la Mesa de la 0.50 a la 0.60.1 («Nombre (copia Mesa).pdf», «Nombre (copia Mesa 2).pdf»…,
# junto a cada PDF que se marcó), a la Papelera, una sola vez (main/VISOR.md §7b, I15; el usuario, 24/12/2026: «elimina la
# configuración de copias en el MAC, que se guarde directamente sobre el original ahora. Elimina también todos los PDF de copias
# que hayamos generado de prueba»). Desde la 0.60.2 la Mesa guarda en el mismo PDF y ya no hace copias.
# Las busca Spotlight (mdfind) y, por si alguna no está en su índice, también en la carpeta TCEE y en «OPO - TCEE» de iCloud
# Drive; solo las que se llaman justo así (MesaLectura.esCopiaMesa: « (copia Mesa)» o « (copia Mesa N)» antes de «.pdf»). Cada
# una va a la Papelera como la manda el Finder (NSFileManager trashItemAtURL, desde osascript en JavaScript): se puede sacar de
# allí con «Devolver». No se borra nada para siempre. Deja la lista en ~/.tcee/mesa/copias-papelera.txt, y con ella no vuelve
# a hacerlo. Nunca para la instalación (la lanza scripts/instalar_app.sh, paso 6).
# Uso: bash main/scripts/papelera_copias_mesa.sh [carpeta TCEE]
set -u
TCEE="${1:-}"
HECHO="$HOME/.tcee/mesa/copias-papelera.txt"
if [ -e "$HECHO" ]; then
  echo "Copias de prueba de la Mesa: ya se llevaron a la Papelera (la lista está en ~/.tcee/mesa/copias-papelera.txt)."
  exit 0
fi
if ! command -v mdfind >/dev/null 2>&1 || ! command -v osascript >/dev/null 2>&1; then
  echo "Copias de prueba de la Mesa: este Mac no tiene mdfind u osascript; no las he buscado (se intentará al volver a instalar)."
  exit 0
fi

LISTA="$(mktemp "${TMPDIR:-/tmp}/tcee-copias.XXXXXX")"
trap 'rm -f "$LISTA" "$LISTA.todas"' EXIT
{
  mdfind -name "copia Mesa" 2>/dev/null
  ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs/OPO - TCEE"
  for carpeta in "$TCEE" "$ICLOUD"; do
    [ -n "$carpeta" ] && [ -d "$carpeta" ] || continue
    find "$carpeta" -name .git -prune -o -type f -iname '*(copia Mesa*' -print 2>/dev/null
  done
} > "$LISTA.todas"
# solo los nombres de las copias (como MesaLectura.esCopiaMesa) y nada de la Papelera
grep -E ' \(copia Mesa( [0-9]+)?\)\.[Pp][Dd][Ff]$' "$LISTA.todas" | grep -v "^$HOME/.Trash/" | sort -u > "$LISTA"
N="$(wc -l < "$LISTA" | tr -d ' ')"
mkdir -p "$(dirname "$HECHO")"
if [ "$N" = "0" ]; then
  echo "# $(date '+%d/%m/%Y %H:%M'): ninguna copia de prueba de la Mesa que llevar a la Papelera" > "$HECHO"
  echo "Copias de prueba de la Mesa: no había ninguna."
  exit 0
fi

echo "Copias de prueba de la Mesa («(copia Mesa)», de la 0.50 a la 0.60.1): $N; a la Papelera (se pueden devolver desde allí):"
echo "# $(date '+%d/%m/%Y %H:%M'): copias de prueba de la Mesa llevadas a la Papelera (sí) o que no se pudieron llevar (no)" > "$HECHO.nuevo"
LLEVADAS=0
while IFS= read -r f; do
  [ -f "$f" ] || continue
  r="$(osascript -l JavaScript - "$f" 2>/dev/null <<'FIN_JXA'
ObjC.import('Foundation');
function run(argv) {
  var url = $.NSURL.fileURLWithPath(argv[0]);
  var hecho = $.NSFileManager.defaultManager.trashItemAtURLResultingItemURLError(url, null, null);
  return hecho ? 'sí' : 'no';
}
FIN_JXA
)"
  [ "$r" = "sí" ] || r="no"
  [ "$r" = "sí" ] && LLEVADAS=$((LLEVADAS + 1))
  echo "$r	$f" >> "$HECHO.nuevo"
  corto="${f/#"$HOME"/\~}"
  if [ "$r" = "sí" ]; then echo "   → Papelera: $corto"; else echo "   ✗ no se ha podido: $corto"; fi
done < "$LISTA"
mv "$HECHO.nuevo" "$HECHO"
echo "   Llevadas a la Papelera: $LLEVADAS de $N (lista en ~/.tcee/mesa/copias-papelera.txt)."
