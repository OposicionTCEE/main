#!/bin/bash
# Autoría de los cambios del temario en git: quién cambió cada fichero (el usuario o Claude) y cuándo. Reglas: main/AUTORIA.md.
#
# Quién lo llama:
#   · los hooks de Claude Code (TCEE/.claude/settings.json), antes y después de Edit, Write, NotebookEdit y Bash:
#       autoria.sh antes  |  autoria.sh despues        (la entrada del hook llega en JSON por la entrada estándar)
#   · «Sincronizar» (sincronizar_todo.sh), antes de subir:     autoria.sh barrer "AAAA-MM-DD HH:MM"
#   · Claude desde la nube, tras escribir en el temario por el puente con el Mac:     autoria.sh firmar <ficheros…>
#   · para ver cómo está:     autoria.sh estado
#
# Dos sistemas. Elige el panel TCEE (0.58 o posterior, ajuste «Autoría automática»), que lo deja escrito en
# temario/.git/autoria/modo; sin ese fichero (o con otra cosa) manda el sistema anterior, intacto en autoria_anterior.sh.
#
# Sistema automático: cada versión de un fichero se FIRMA al escribirse y se guarda a nombre de quien la firmó.
#   · Claude edita con Edit/Write/NotebookEdit → firma este script al terminar la herramienta.
#   · Claude lanza una orden (Bash) → FOTO de lo pendiente antes de la orden; al terminar, lo que cambió desde la foto es de
#     Claude, salvo lo que el usuario guardó en VS Code en ese rato.
#   · El usuario guarda en VS Code → firma el panel (usuario.tsv). Claude desde la nube → «autoria.sh firmar».
#   · Lo que nadie firmó: si apareció con una orden de Claude en marcha (hay una foto abierta que no lo tenía), es de Claude;
#     si no, del usuario, como en el sistema anterior.
# Los guardados se hacen por TURNOS (cerrojo propio) y con la versión exacta de cada fichero en un índice temporal: no pasan
# por el índice compartido, así que no se pisan entre sesiones ni fallan por «index.lock».
# Nunca bloquea a Claude salvo en un caso: un «git commit» a mano en el temario (el gancho ya guarda solo).
#
# Ficheros, en temario/.git/autoria/ (no viajan con git):
#   modo               automatico | anterior (lo escribe el panel)
#   claude.tsv         firmas de Claude: «huella TAB ruta TAB fecha TAB origen» (origen: edicion, orden, nube, presuncion)
#   usuario.tsv        firmas del usuario, del panel: «huella TAB ruta TAB fecha TAB vscode» (huella «-» = borrado)
#   guardando.tsv      marcas del panel justo antes de que VS Code escriba: «ruta TAB fecha» (para esperar su firma)
#   fotos/SESION+ID    lo pendiente al empezar cada orden de Claude: «#inicio TAB fecha …» y «ruta TAB huella TAB modo»
#   cerrojo/           el turno (dentro, «dueno»: pid, máquina, fecha y quién)
#   registro.log       avisos (turno no conseguido, guardado fallido…); tmp/  temporales

accion="$1"; [ $# -gt 0 ] && shift
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
RAIZ="${CLAUDE_PROJECT_DIR:-$(cd "$DIR/../.." && pwd)}"
T="$(cd "$RAIZ/temario" 2>/dev/null && pwd -P)" || exit 0
[ -d "$T/.git" ] || exit 0
A="$T/.git/autoria"
ORIGEN_PWD="$PWD"

# ---- ¿qué sistema manda en este Mac? ----
if [ "$(cat "$A/modo" 2>/dev/null)" != automatico ]; then
  case "$accion" in
    antes|despues) [ -f "$DIR/autoria_anterior.sh" ] && exec bash "$DIR/autoria_anterior.sh" "$accion"; exit 0 ;;
    barrer) exit 10 ;;   # Sincronizar guarda como siempre
    firmar) echo "autoria.sh: la autoría automática no está activa en este Mac (panel anterior a la 0.58 o desactivada en Ajustes): guarda a mano, como dice main/AUTORIA.md." >&2; exit 3 ;;
    estado) echo "modo=anterior"; exit 0 ;;
    *) exit 0 ;;
  esac
fi

# ======================================================================= sistema automático
cd "$T" || exit 0
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
export GIT_OPTIONAL_LOCKS=0 GIT_LITERAL_PATHSPECS=1 LC_ALL=C
TAB="$(printf '\t')"
mkdir -p "$A/fotos" "$A/tmp" 2>/dev/null
TMP="$A/tmp/t.$$"
TURNO=0
MAQUINA="$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo maquina)"
CEROS=0000000000000000000000000000000000000000
VIDA_FOTO=10800   # una foto sin cerrar (orden cancelada) se cierra sola a las 3 horas

log() { printf '%s [%s %s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$accion" "$$" "$*" >> "$A/registro.log" 2>/dev/null; }
ahora() { date +%s; }
# segundos de la última modificación (Linux: stat -c; macOS: stat -f); solo si es un número
mtime() { local t; t="$(stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null)"; case "$t" in ''|*[!0-9]*) ;; *) echo "$t" ;; esac; }
mtime_max() { local r t m=0; while IFS= read -r r; do t="$(mtime "$r")"; [ -n "$t" ] && [ "$t" -gt "$m" ] && m="$t"; done; [ "$m" -gt 0 ] || m="$(ahora)"; echo "$m"; }
limpio() { printf '%s' "$1" | tr -c 'A-Za-z0-9_.-' '_'; }
# cada agente (la sesión y cada subagente, que pueden lanzar órdenes a la vez) tiene sus propias fotos
clave_sesion() { local s a; s="$(limpio "$(campo session_id)")"; a="$(limpio "$(campo agent_id)")"; printf '%s%s' "${s:-sin-sesion}" "${a:+-$a}"; }
# códigos de tema de las rutas leídas, p. ej. «3.A.39 3.B.37»
temas_de() { sed -n 's#^Ejercicio-[^/]*/Parte-[^/]*/\([^/]*\)/.*#\1#p' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
en_conflicto() { [ -d .git/rebase-merge ] || [ -d .git/rebase-apply ] || [ -f .git/MERGE_HEAD ] || [ -f .git/CHERRY_PICK_HEAD ] || [ -f .git/REVERT_HEAD ]; }

# ---------------------------------------------------------------- entrada del hook (JSON)
entrada=""
leer_entrada() { entrada="$(cat 2>/dev/null | tr '\r\n' '  ')"; }
# valor de texto de la primera clave "$1" (sin las comillas escapadas que haya dentro de otros textos)
campo() {
  printf '%s\n' "$entrada" | awk -v k="\"$1\"" '
    function valor(s, k,    i, p, j, n, c, ini, r) {
      n = length(s); i = 1
      while (i <= n) {
        p = index(substr(s, i), k); if (p == 0) return ""
        p = i + p - 1; j = p + length(k); i = j
        if (p > 1 && substr(s, p - 1, 1) == "\\") continue
        while (substr(s, j, 1) == " " || substr(s, j, 1) == "\t") j++
        if (substr(s, j, 1) != ":") continue
        j++
        while (substr(s, j, 1) == " " || substr(s, j, 1) == "\t") j++
        if (substr(s, j, 1) != "\"") return ""
        ini = j + 1; j = ini
        while (j <= n) { c = substr(s, j, 1); if (c == "\\") { j += 2; continue }; if (c == "\"") break; j++ }
        r = substr(s, ini, j - ini)
        gsub(/\\\\/, "\001", r); gsub(/\\"/, "\"", r); gsub(/\\\//, "/", r)
        gsub(/\\n/, "\n", r); gsub(/\\t/, "\t", r); gsub(/\\r/, " ", r)
        gsub(/\\u[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]/, "?", r)
        return r
      }
      return ""
    }
    { printf "%s", valor($0, k) }'
}
# ruta del temario (relativa) de un fichero dado como ruta absoluta o relativa a $2; falla si está fuera
ruta_del_temario() {
  local f="$1" d resto
  [ -n "$f" ] || return 1
  case "$f" in /*) ;; *) f="${2:-$ORIGEN_PWD}/$f" ;; esac
  d="$(dirname "$f")"; resto="$(basename "$f")"
  while [ ! -d "$d" ] && [ "$d" != / ] && [ "$d" != . ]; do resto="$(basename "$d")/$resto"; d="$(dirname "$d")"; done
  d="$(cd "$d" 2>/dev/null && pwd -P)" || return 1
  f="$d/$resto"
  case "$f" in "$T"/.git/*) return 1 ;; "$T"/*) printf '%s' "${f#"$T"/}" ;; *) return 1 ;; esac
}

# ---------------------------------------------------------------- «git commit» a mano en el temario
MENSAJE_BLOQUEO="Autoría automática activa en el temario: no hagas «git commit» a mano. El gancho guarda solo, a nombre de Claude, \
todo lo que cambie esta orden (y a nombre del usuario lo que él guarde en VS Code); un commit a mano se llevaría también los \
cambios pendientes de otras sesiones y del usuario. Repite la orden sin la parte de git (main/AUTORIA.md)."
# 0 si la orden $1 hace «git commit» en el temario ($2: carpeta de trabajo de la sesión)
commit_a_mano() {
  local en_t=0
  case "$2" in "$T"|"$T"/*|"$RAIZ/temario"|"$RAIZ/temario"/*) en_t=1 ;; esac
  printf '%s\n' "$1" | awk -v cd_t="$en_t" '
    function destino(arg, actual) {
      if (arg == "" || arg == "~") return 0
      if (arg ~ /temario/) return 1
      if (arg ~ /^[\/~]/ || arg ~ /^\.\.(\/|$)/) return 0
      return actual
    }
    {
      n = split($0, seg, /[;&|()]/)
      for (i = 1; i <= n; i++) {
        m = split(seg[i], w, /[ \t]+/); k = 0
        for (j = 1; j <= m; j++) { t = w[j]; gsub(/^[\042\047\140]+/, "", t); gsub(/[\042\047\140]+$/, "", t); if (t != "") tok[++k] = t }
        if (k == 0) continue
        j = 1
        while (j <= k && tok[j] ~ /^[A-Za-z_][A-Za-z0-9_]*=/) j++
        if (j > k) continue
        if (tok[j] == "cd" || tok[j] == "pushd") { cd_t = destino(j < k ? tok[j + 1] : "", cd_t); continue }
        if (tok[j] !~ /(^|\/)git$/) continue
        dest = cd_t; j++
        while (j <= k) {
          if (tok[j] == "-C") { dest = destino(j < k ? tok[j + 1] : "", dest); j += 2; continue }
          if (tok[j] ~ /^--(git-dir|work-tree)=/) { dest = (tok[j] ~ /temario/); j++; continue }
          if (tok[j] == "--git-dir" || tok[j] == "--work-tree") { dest = (j < k && tok[j + 1] ~ /temario/); j += 2; continue }
          if (tok[j] == "-c" || tok[j] == "--namespace" || tok[j] == "--exec-path") { j += 2; continue }
          if (tok[j] ~ /^-/) { j++; continue }
          break
        }
        if (j <= k && tok[j] == "commit" && dest) { hay = 1; exit }
      }
    }
    END { exit hay ? 0 : 1 }'
}

# ---------------------------------------------------------------- el turno
tomar_turno() {   # tomar_turno SEGUNDOS: espera su turno como mucho ese tiempo
  local hasta d="$A/cerrojo"
  hasta=$(( $(ahora) + ${1:-15} ))
  while :; do
    if mkdir "$d" 2>/dev/null; then
      printf '%s %s %s %s\n' "$$" "$MAQUINA" "$(ahora)" "$accion" > "$d/dueno" 2>/dev/null
      TURNO=1; return 0
    fi
    cerrojo_abandonado && continue
    [ "$(ahora)" -lt "$hasta" ] || return 1
    sleep 0.1
  done
}
# rompe el cerrojo si su dueño ya no existe (misma máquina) o lo tiene desde hace más de 60 s
cerrojo_abandonado() {
  local d="$A/cerrojo" info desde roto pid maq
  info="$(cat "$d/dueno" 2>/dev/null)"
  if [ -z "$info" ]; then
    desde="$(mtime "$d")"; [ -n "$desde" ] && [ $(( $(ahora) - desde )) -gt 10 ] || return 1
  else
    pid="${info%% *}"; maq="$(printf '%s' "$info" | cut -d' ' -f2)"; desde="$(printf '%s' "$info" | cut -d' ' -f3)"
    case "$desde" in ''|*[!0-9]*) desde=0 ;; esac
    if [ "$maq" = "$MAQUINA" ] && ! kill -0 "$pid" 2>/dev/null; then :
    elif [ $(( $(ahora) - desde )) -gt 60 ]; then :
    else return 1; fi
    [ "$(cat "$d/dueno" 2>/dev/null)" = "$info" ] || return 1   # entretanto lo ha cogido otro
  fi
  roto="$A/tmp/cerrojo-roto.$$.$RANDOM"
  mv "$d" "$roto" 2>/dev/null || return 1
  rm -rf "$roto" 2>/dev/null
  log "cerrojo abandonado roto (${info:-sin dueño})"
  return 0
}
soltar_turno() {
  [ "$TURNO" = 1 ] || return 0
  TURNO=0
  rm -rf "$A/cerrojo" 2>/dev/null || mv "$A/cerrojo" "$A/tmp/cerrojo-suelto.$$.$RANDOM" 2>/dev/null
}
trap 'soltar_turno; rm -f "$TMP".* 2>/dev/null' EXIT
trap 'exit 143' TERM INT HUP

# ---------------------------------------------------------------- qué hay pendiente y de quién es
# pendientes [w]: «ruta TAB huella TAB modo» de todo lo que difiere de HEAD (huella «-»: borrado). Con w, las versiones se
# escriben en la base de git para poder guardarlas.
pendientes() {
  local w="$1" r
  { git diff HEAD --name-only -z --no-renames --no-ext-diff 2>/dev/null
    git ls-files -z --others --exclude-standard 2>/dev/null; } | tr '\0' '\n' | sort -u > "$TMP.rutas"
  : > "$TMP.fich"; : > "$TMP.otros"
  while IFS= read -r r; do
    case "$r" in ''|*"$TAB"*) continue ;; esac
    if [ -L "$r" ]; then
      printf '%s\t%s\t120000\n' "$r" "$(printf '%s' "$(readlink "$r")" | git hash-object ${w:+-w} --stdin 2>/dev/null)" >> "$TMP.otros"
    elif [ -f "$r" ]; then
      if [ -x "$r" ]; then printf '%s\t100755\n' "$r"; else printf '%s\t100644\n' "$r"; fi >> "$TMP.fich"
    elif [ ! -e "$r" ]; then
      printf '%s\t-\t0\n' "$r" >> "$TMP.otros"
    fi
  done < "$TMP.rutas"
  if [ -s "$TMP.fich" ]; then
    cut -f1 "$TMP.fich" | git hash-object ${w:+-w} --stdin-paths > "$TMP.huellas" 2>/dev/null
    if [ "$(wc -l < "$TMP.huellas")" -ne "$(wc -l < "$TMP.fich")" ]; then
      # alguno desapareció entre medias: uno a uno, para no emparejar mal rutas y huellas
      : > "$TMP.huellas"
      while IFS="$TAB" read -r r _; do
        git hash-object ${w:+-w} -- "$r" 2>/dev/null >> "$TMP.huellas" || echo "?" >> "$TMP.huellas"
      done < "$TMP.fich"
    fi
    paste "$TMP.fich" "$TMP.huellas" | awk -F'\t' -v OFS='\t' 'NF == 3 && $3 ~ /^[0-9a-f]+$/ { print $1, $3, $2 }'
  fi
  awk -F'\t' 'NF == 3 && $2 != ""' "$TMP.otros"
}

# quien LISTA: a cada línea «ruta TAB huella TAB modo» le añade «TAB autor TAB fecha TAB origen» con la firma más reciente de
# esa versión (autor claude, usuario o ?). Los borrados (huella «-») se buscan por ruta. A igual fecha, gana el usuario.
quien() {
  local f regs=()
  for f in claude.tsv.1 claude.tsv usuario.tsv.1 usuario.tsv; do [ -s "$A/$f" ] && regs+=("$A/$f"); done
  awk -F'\t' -v OFS='\t' -v lista="$1" '
    FILENAME == lista { n++; l[n] = $0; c = ($2 == "-") ? ("-" SUBSEP $1) : $2; k[n] = c; quiero[c] = 1; next }
    { c = ($1 == "-") ? ("-" SUBSEP $2) : $1
      if (c in quiero) {
        a = (FILENAME ~ /usuario\.tsv/) ? "usuario" : "claude"
        if (!(c in t) || $3 + 0 >= t[c]) { t[c] = $3 + 0; au[c] = a; o[c] = $4 }
      } }
    END { for (i = 1; i <= n; i++) if (k[i] in t) print l[i], au[k[i]], t[k[i]], o[k[i]]; else print l[i], "?", 0, "" }
  ' "$1" "${regs[@]}"
}

# presuncion LISTA [FOTO]: a cada línea le añade «TAB claude TAB orden|edicion» si esa versión apareció con una herramienta
# de Claude en marcha (alguna foto abierta, salvo FOTO, no la tenía; las de Edit/Write solo miran su fichero) o
# «TAB usuario TAB presuncion» si no
presuncion() {
  local f fotos=()
  for f in "$A"/fotos/*; do
    [ -f "$f" ] || continue
    case "$f" in *.tmp) continue ;; esac
    [ -n "$2" ] && [ "$f" = "$2" ] && continue
    fotos+=("$f")
  done
  if [ ${#fotos[@]} -eq 0 ]; then awk -v OFS='\t' '{ print $0, "usuario", "presuncion" }' "$1"; return; fi
  awk -F'\t' -v OFS='\t' -v lista="$1" '
    FILENAME == lista { n++; l[n] = $0; r[n] = $1; h[n] = $2; next }
    FNR == 1 { nf++; ed[nf] = ($1 == "#edicion") ? $5 : ""; next }
    { v[nf, $1] = $2 }
    END { for (i = 1; i <= n; i++) { a = "usuario"; o = "presuncion"
            for (j = 1; j <= nf; j++) {
              if (ed[j] != "" && ed[j] != r[i]) continue
              if (!((j, r[i]) in v) || v[j, r[i]] != h[i]) { a = "claude"; o = (ed[j] != "") ? "edicion" : "orden"; break }
            }
            print l[i], a, o } }' "$1" "${fotos[@]}"
}

# esperar_firmas Q: si alguna versión sin firma de Q (salida de «quien») es de un fichero que el usuario está guardando ahora
# mismo en VS Code (el panel deja una marca en guardando.tsv justo antes de escribir), espera hasta 1,5 s a que el panel la
# firme y deja en Q el resultado nuevo. Sin marca no espera: lo que deja una orden de Claude no se retrasa.
esperar_firmas() {
  local q="$1" i
  [ -s "$A/guardando.tsv" ] || return 0
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    awk -F'\t' -v a="$(ahora)" -v marcas="$A/guardando.tsv" '
      FILENAME == marcas { if ($2 + 3 >= a) m[$1] = 1; next }
      $4 == "?" && ($1 in m) { hay = 1 }
      END { exit hay ? 0 : 1 }' "$A/guardando.tsv" "$q" || return 0
    sleep 0.1
    cut -f1-3 "$q" > "$TMP.eq"; quien "$TMP.eq" > "$q"
  done
  return 0
}

firmar_claude() {   # firmar_claude ORIGEN < «ruta TAB huella …»
  awk -F'\t' -v OFS='\t' -v t="$(ahora)" -v o="$1" '$2 != "" { print $2, $1, t, o }' >> "$A/claude.tsv"
}

# ---------------------------------------------------------------- guardar en git
# guardar AUTOR FECHA MENSAJE LISTA: un commit con las versiones de LISTA («ruta TAB huella TAB modo»; huella «-»: borrar),
# hecho en un índice temporal a partir de HEAD; HEAD solo se mueve si nadie lo ha movido entre medias (si no, otra vez).
guardar() {
  local autor="$1" fecha="$2" msj="$3" lista="$4" idx="$A/tmp/indice.$$" head arbol nuevo intento zona
  [ -s "$lista" ] || return 0
  zona="$(date +%z)"
  for intento in 1 2 3 4 5 6 7 8; do
    en_conflicto && return 1   # ha empezado una sincronización: se guardará al terminar
    head="$(git rev-parse -q --verify HEAD 2>/dev/null)" || return 1
    rm -f "$idx"
    GIT_INDEX_FILE="$idx" git read-tree "$head" 2>/dev/null || { rm -f "$idx"; return 1; }
    awk -F'\t' -v z="$CEROS" '{ if ($2 == "-") printf "0 %s\t%s\n", z, $1; else printf "%s %s\t%s\n", $3, $2, $1 }' "$lista" \
      | GIT_INDEX_FILE="$idx" git update-index --index-info 2>/dev/null || { rm -f "$idx"; return 1; }
    arbol="$(GIT_INDEX_FILE="$idx" git write-tree 2>/dev/null)"; rm -f "$idx"
    [ -n "$arbol" ] || return 1
    [ "$arbol" = "$(git rev-parse "$head^{tree}" 2>/dev/null)" ] && return 0   # ya estaba guardado
    if [ "$autor" = claude ]; then
      nuevo="$(GIT_AUTHOR_NAME=Claude GIT_AUTHOR_EMAIL=noreply@anthropic.com GIT_AUTHOR_DATE="@$fecha $zona" \
               git commit-tree "$arbol" -p "$head" -m "$msj" 2>/dev/null)" || return 1
    else
      nuevo="$(GIT_AUTHOR_DATE="@$fecha $zona" git commit-tree "$arbol" -p "$head" -m "$msj" 2>/dev/null)" || return 1
    fi
    if git update-ref -m "autoria: $msj" HEAD "$nuevo" "$head" 2>/dev/null; then
      cut -f1 "$lista" >> "$A/indice-pendiente"
      return 0
    fi
    sleep 0.1   # HEAD se movió (un guardado fuera del turno): otra vez desde el HEAD nuevo
  done
  return 1
}

# el índice compartido (el que miran «git status» y VS Code) igual que HEAD en las rutas ya guardadas; si está ocupado, reintenta
# y, si no puede, lo deja para el próximo turno
poner_indice_al_dia() {
  [ -s "$A/indice-pendiente" ] || return 0
  local f="$TMP.indice" i
  mv "$A/indice-pendiente" "$f" 2>/dev/null || return 0
  sort -u "$f" -o "$f"
  for i in 1 2 3 4 5 6 7 8 9 10; do
    if tr '\n' '\0' < "$f" | git reset -q HEAD --pathspec-from-file=- --pathspec-file-nul >/dev/null 2>&1; then return 0; fi
    sleep 0.2
  done
  cat "$f" >> "$A/indice-pendiente"
  log "índice compartido ocupado: se pondrá al día en el próximo turno"
}

mensaje() {   # mensaje AUTOR LISTA(«ruta huella modo autor fecha origen»)
  local temas; temas="$(cut -f1 "$2" | temas_de)"
  if [ "$1" = usuario ]; then printf 'Marcelo: cambios propios%s' "${temas:+ ($temas)}"; return; fi
  awk -F'\t' -v t="$temas" '
    { n++; o[$6]++; b = $1; sub(/.*\//, "", b); if (!(b in vb)) { vb[b] = 1; nb++; bs = bs (nb > 1 ? ", " : "") b }
      if ($1 !~ /\/(Img|Code)\//) nofig = 1 }
    END { if (o["edicion"] == n) m = "edición de " (nb <= 3 ? bs : nb " ficheros")
          else if (o["orden"] + o["presuncion"] == n) m = nofig ? "cambios hechos con una orden" : "figuras y código de figuras"
          else if (o["nube"] == n) m = "cambios hechos desde la nube"
          else m = "cambios"
          printf "Claude: %s%s", m, (t != "" ? " (" t ")" : "") }' "$2"
}

# guardar_de AUTOR FICHERO [MENSAJE] [FECHA]: guarda las líneas de FICHERO («ruta huella modo autor fecha origen») de ese autor
guardar_de() {
  local autor="$1" msj="$3" fecha="$4"
  awk -F'\t' -v a="$autor" '$4 == a' "$2" > "$TMP.g"
  [ -s "$TMP.g" ] || return 0
  if [ -z "$fecha" ]; then
    fecha="$(awk -F'\t' '$5 + 0 > m { m = $5 + 0 } END { print m + 0 }' "$TMP.g")"
    [ "$fecha" -gt 0 ] 2>/dev/null || fecha="$(cut -f1 "$TMP.g" | mtime_max)"
  fi
  [ -n "$msj" ] || msj="$(mensaje "$autor" "$TMP.g")"
  cut -f1-3 "$TMP.g" > "$TMP.gl"
  guardar "$autor" "$fecha" "$msj" "$TMP.gl" || log "no se pudo guardar ($autor): $(cut -f1 "$TMP.gl" | tr '\n' ' ')"
}

# al_dia [RUTA]: guarda lo pendiente que tiene firma; con RUTA, también esa aunque no la tenga (por presunción)
al_dia() {
  local extra="$1"
  pendientes w > "$TMP.p"
  if [ -s "$TMP.p" ]; then
    quien "$TMP.p" > "$TMP.q"
    if [ -n "$extra" ]; then
      esperar_firmas "$TMP.q"
      awk -F'\t' -v OFS='\t' -v r="$extra" '$4 == "?" && $1 == r { print $1, $2, $3 }' "$TMP.q" > "$TMP.x"
      if [ -s "$TMP.x" ]; then
        presuncion "$TMP.x" | awk -F'\t' -v OFS='\t' '{ print $1, $2, $3, $4, 0, $5 }' > "$TMP.xp"
        awk -F'\t' -v r="$extra" '!($4 == "?" && $1 == r)' "$TMP.q" > "$TMP.q2"
        cat "$TMP.xp" >> "$TMP.q2"; mv -f "$TMP.q2" "$TMP.q"
      fi
    fi
    guardar_de usuario "$TMP.q"
    guardar_de claude "$TMP.q"
  fi
  poner_indice_al_dia
  mantenimiento
}

# ---------------------------------------------------------------- fotos de las órdenes de Claude
hacer_foto() {   # hacer_foto SESION ID
  local f="$A/fotos/$1+$2"
  { printf '#inicio\t%s\t%s\t%s\n' "$(ahora)" "$1" "$2"; pendientes w; } > "$f.tmp" 2>/dev/null
  mv -f "$f.tmp" "$f"
}

# foto de una edición (Edit, Write, NotebookEdit): solo su fichero, y solo si no estaba igual que en HEAD
hacer_foto_edicion() {   # hacer_foto_edicion SESION ID RUTA
  local f="$A/fotos/$1+$2" r="$3" h=""
  if [ -f "$r" ]; then
    h="$(git hash-object -w -- "$r" 2>/dev/null)"
    [ -n "$h" ] && [ "$h" = "$(git rev-parse -q --verify "HEAD:$r" 2>/dev/null)" ] && h=""
  elif [ ! -e "$r" ] && git cat-file -e "HEAD:$r" 2>/dev/null; then h=-
  fi
  { printf '#edicion\t%s\t%s\t%s\t%s\n' "$(ahora)" "$1" "$2" "$r"
    if [ -n "$h" ]; then printf '%s\t%s\t%s\n' "$r" "$h" "$( [ "$h" = - ] && echo 0 || { [ -x "$r" ] && echo 100755 || echo 100644; } )"; fi
  } > "$f.tmp" 2>/dev/null
  mv -f "$f.tmp" "$f"
}

# cerrar_foto FOTO [rehacer]: lo que cambió desde la foto se guarda (lo que ya estaba pendiente antes, a nombre de quien
# corresponda; lo que dejó la orden, de Claude salvo lo guardado por el usuario en VS Code en ese rato) y se quita la foto
# (con «rehacer», se vuelve a hacer desde ahora: la orden sigue en marcha)
cerrar_foto() {
  local foto="$1" inicio base objetivo origen t_act
  [ -f "$foto" ] || return 0
  base="$(basename "$foto")"
  inicio="$(head -1 "$foto" | cut -f2)"; case "$inicio" in ''|*[!0-9]*) inicio=0 ;; esac
  objetivo=""; origen=orden
  [ "$(head -1 "$foto" | cut -f1)" = "#edicion" ] && { objetivo="$(head -1 "$foto" | cut -f5)"; origen=edicion; }
  t_act="$(ahora)"; pendientes w > "$TMP.act"
  if [ -n "$objetivo" ]; then awk -F'\t' -v r="$objetivo" '$1 == r' "$TMP.act" > "$TMP.act1"; mv -f "$TMP.act1" "$TMP.act"; fi
  awk -F'\t' -v OFS='\t' -v foto="$foto" '
    FILENAME == foto { if (FNR > 1) { h[$1] = $2; m[$1] = $3 }; next }
    !($1 in h) { print $1, $2, $3, "", ""; next }
    h[$1] != $2 { print $1, $2, $3, h[$1], m[$1] }' "$foto" "$TMP.act" > "$TMP.camb"
  if [ -s "$TMP.camb" ]; then
    # 1) lo que ya estaba pendiente al empezar la orden y la orden ha cambiado: antes, y a nombre de quien corresponda
    awk -F'\t' -v OFS='\t' '$4 != "" { print $1, $4, $5 }' "$TMP.camb" > "$TMP.prev"
    if [ -s "$TMP.prev" ]; then
      quien "$TMP.prev" > "$TMP.pq"
      awk -F'\t' -v OFS='\t' '$4 == "?" { print $1, $2, $3 }' "$TMP.pq" > "$TMP.ps"
      { awk -F'\t' '$4 != "?"' "$TMP.pq"
        [ -s "$TMP.ps" ] && presuncion "$TMP.ps" "$foto" | awk -F'\t' -v OFS='\t' -v i="$inicio" '{ print $1, $2, $3, $4, i, $5 }'
      } > "$TMP.pa"
      guardar_de usuario "$TMP.pa"
      guardar_de claude "$TMP.pa"
    fi
    # 2) lo que deja la orden: de Claude, salvo lo que el usuario guardó en VS Code mientras tanto
    cut -f1-3 "$TMP.camb" > "$TMP.ah"
    quien "$TMP.ah" > "$TMP.aq"
    esperar_firmas "$TMP.aq"   # un guardado del usuario de este mismo instante puede no estar firmado aún
    awk -F'\t' -v OFS='\t' -v i="$inicio" '!($4 == "usuario" && $5 + 2 >= i) && $4 != "claude" { print $1, $2, $3 }' "$TMP.aq" | firmar_claude "$origen"
  fi
  if [ "$2" = rehacer ]; then
    # la orden sigue en marcha: la foto nueva es justo lo ya repartido (no una foto de ahora, que daría por anterior a la
    # orden lo que ella misma escriba mientras se guarda)
    { head -1 "$foto" | awk -F'\t' -v OFS='\t' -v t="$t_act" '{ $2 = t; print }'; cat "$TMP.act"; } > "$foto.tmp" 2>/dev/null
    mv -f "$foto.tmp" "$foto"
  else
    rm -f "$foto"
  fi
  al_dia_sin_mantenimiento
}
al_dia_sin_mantenimiento() { local MANT_NO=1; al_dia; }

# fotos de órdenes anteriores de la misma sesión que no llegaron a terminar (canceladas): la sesión ya va por otra herramienta
cerrar_fotos_sesion() {   # cerrar_fotos_sesion SESION ID_ACTUAL
  local f
  for f in "$A/fotos/$1+"*; do
    [ -f "$f" ] || continue
    case "$f" in *.tmp) continue ;; "$A/fotos/$1+$2") continue ;; esac
    cerrar_foto "$f"
  done
}

mantenimiento() {
  [ -n "$MANT_NO" ] && return 0
  local sello="$A/tmp/mantenimiento" f t
  t="$(mtime "$sello")"; [ -n "$t" ] && [ $(( $(ahora) - t )) -lt 300 ] && return 0
  : > "$sello"
  for f in claude.tsv usuario.tsv guardando.tsv registro.log; do
    [ -f "$A/$f" ] && [ $(( $(wc -c < "$A/$f") )) -gt 2000000 ] && mv -f "$A/$f" "$A/$f.1"
  done
  find "$A/tmp" -type f ! -name mantenimiento -mmin +60 -exec rm -f {} + 2>/dev/null
  find "$A/tmp" -mindepth 1 -type d -mmin +60 -exec rm -rf {} + 2>/dev/null
  for f in "$A"/fotos/*; do
    [ -f "$f" ] || continue
    t="$(mtime "$f")"; [ -n "$t" ] || continue
    case "$f" in *.tmp) [ $(( $(ahora) - t )) -gt 3600 ] && rm -f "$f"; continue ;; esac
    [ $(( $(ahora) - t )) -gt "$VIDA_FOTO" ] && { log "orden sin terminar desde hace 3 h: se cierra ($(basename "$f"))"; local MANT_NO=1; cerrar_foto "$f"; }
  done
}

# ---------------------------------------------------------------- acciones
hook_antes() {
  leer_entrada
  local herr sesion id ruta cwd conflicto=""
  herr="$(campo tool_name)"; cwd="$(campo cwd)"; sesion="$(clave_sesion)"
  id="$(limpio "$(campo tool_use_id)")"
  # a mitad de una sincronización (rebase o fusión): solo fotos; nada de guardar ni de bloquear (resolverla puede pedir commits)
  en_conflicto && conflicto=1
  if [ "$herr" = Bash ]; then
    if [ -z "$conflicto" ] && commit_a_mano "$(campo command)" "$cwd"; then
      log "bloqueado un git commit a mano en el temario (sesión $sesion)"
      printf '%s\n' "$MENSAJE_BLOQUEO" >&2
      exit 2
    fi
    [ -n "$id" ] || id="sin-id-$$"
    hacer_foto "$sesion" "$id"
    [ -n "$conflicto" ] && return 0
    if tomar_turno 5; then cerrar_fotos_sesion "$sesion" "$id"; al_dia; fi
  else
    ruta="$(ruta_del_temario "$(campo file_path)" "$cwd")" || ruta="$(ruta_del_temario "$(campo notebook_path)" "$cwd")" || ruta=""
    [ -n "$ruta" ] && [ -n "$id" ] && hacer_foto_edicion "$sesion" "$id" "$ruta"
    [ -n "$conflicto" ] && return 0
    tomar_turno 15 || { log "sin turno antes de editar ${ruta:-un fichero}"; return 0; }
    cerrar_fotos_sesion "$sesion" "$id"
    al_dia "$ruta"
  fi
}

hook_despues() {
  leer_entrada
  local herr evento sesion id ruta cwd h
  herr="$(campo tool_name)"; evento="$(campo hook_event_name)"; cwd="$(campo cwd)"; sesion="$(clave_sesion)"
  id="$(limpio "$(campo tool_use_id)")"
  if [ "$herr" = Bash ]; then
    en_conflicto && return 0   # la foto se cierra después de la sincronización (siguiente herramienta de la sesión)
    tomar_turno 20 || { log "sin turno al terminar una orden: se guardará más tarde (foto $sesion+$id)"; return 0; }
    [ -n "$id" ] && cerrar_foto "$A/fotos/$sesion+$id"
    al_dia
  else
    ruta="$(ruta_del_temario "$(campo file_path)" "$cwd")" || ruta="$(ruta_del_temario "$(campo notebook_path)" "$cwd")" || ruta=""
    if [ -n "$ruta" ] && [ "$evento" != PostToolUseFailure ]; then
      # la versión que deja la herramienta es de Claude, salvo que el usuario la haya guardado justo después en VS Code
      if [ -f "$ruta" ]; then h="$(git hash-object -w -- "$ruta" 2>/dev/null)"; elif [ ! -e "$ruta" ]; then h=-; else h=""; fi
      if [ -n "$h" ]; then
        printf '%s\t%s\t100644\n' "$ruta" "$h" > "$TMP.e"
        quien "$TMP.e" | awk -F'\t' -v OFS='\t' -v a="$(ahora)" '!($4 == "usuario" && $5 + 5 >= a) { print $1, $2 }' | firmar_claude edicion
      fi
    fi
    [ -n "$id" ] && rm -f "$A/fotos/$sesion+$id"   # firmada (o fallida): la edición ya no está en marcha
    en_conflicto && return 0
    tomar_turno 15 || { log "sin turno tras editar ${ruta:-un fichero}: se guardará más tarde"; return 0; }
    al_dia
  fi
}

# Sincronizar: todo lo pendiente queda guardado, cada cosa a nombre de quien corresponda; lo que no tiene firma ni apareció con
# una orden de Claude en marcha, a nombre del usuario, como siempre ha hecho Sincronizar
barrer() {
  local fecha="${1:-$(date '+%Y-%m-%d %H:%M')}" f t i
  en_conflicto && exit 0
  tomar_turno 60 || { echo "No se pudo guardar el temario: otra sesión lo está usando. Vuelve a sincronizar en un momento." >&2; exit 1; }
  for f in "$A"/fotos/*; do
    [ -f "$f" ] || continue
    case "$f" in *.tmp) continue ;; esac
    t="$(mtime "$f")"
    if [ -n "$t" ] && [ $(( $(ahora) - t )) -le "$VIDA_FOTO" ]; then cerrar_foto "$f" rehacer; else cerrar_foto "$f"; fi
  done
  al_dia
  pendientes w > "$TMP.p"
  if [ -s "$TMP.p" ]; then
    quien "$TMP.p" > "$TMP.q"; esperar_firmas "$TMP.q"
    guardar_de usuario "$TMP.q"   # lo que el panel acababa de firmar
    awk -F'\t' -v OFS='\t' '$4 == "?" { print $1, $2, $3 }' "$TMP.q" > "$TMP.p"
  fi
  if [ -s "$TMP.p" ]; then
    presuncion "$TMP.p" | awk -F'\t' -v OFS='\t' '{ print $1, $2, $3, $4, 0, $5 }' > "$TMP.r"
    guardar_de claude "$TMP.r"
    awk -F'\t' '$4 == "usuario"' "$TMP.r" > "$TMP.ru"
    [ -s "$TMP.ru" ] && guardar_de usuario "$TMP.ru" "Cambios del $fecha ($(cut -f1 "$TMP.ru" | temas_de))"
  fi
  poner_indice_al_dia
  for i in 1 2 3 4 5 6 7 8 9 10; do git reset -q >/dev/null 2>&1 && break; sleep 0.2; done   # nada preparado a medias
  return 0
}

# desde la nube (puente con el Mac): firma como de Claude la versión actual de los ficheros indicados; las guarda el siguiente
# gancho del Mac o Sincronizar. No escribe nada en git (desde el puente, git no puede borrar sus ficheros de bloqueo).
firmar_nube() {
  [ $# -gt 0 ] || { echo "uso: autoria.sh firmar <ficheros del temario…>" >&2; return 1; }
  local r rel n=0
  for r in "$@"; do
    rel="$(ruta_del_temario "$r" "$ORIGEN_PWD")" || rel="$(ruta_del_temario "$r" "$T")" || { echo "fuera del temario: $r" >&2; continue; }
    if [ -f "$rel" ]; then printf '%s\t%s\t100644\n' "$rel" "$(git hash-object -- "$rel" 2>/dev/null)"
    elif [ ! -e "$rel" ]; then printf '%s\t-\t0\n' "$rel"; fi
  done | firmar_claude nube
  return 0
}

estado() {
  echo "modo=automatico"
  pendientes > "$TMP.p"; quien "$TMP.p" > "$TMP.q"
  awk -F'\t' '{ c[$4]++ } END { printf "pendientes=%d usuario=%d claude=%d sin_firma=%d\n", NR, c["usuario"], c["claude"], c["?"] }' "$TMP.q"
  echo "ordenes_en_marcha=$(ls "$A/fotos" 2>/dev/null | grep -vc '\.tmp$')"
  [ -d "$A/cerrojo" ] && echo "turno=$(cat "$A/cerrojo/dueno" 2>/dev/null)"
  [ -s "$A/registro.log" ] && echo "ultimo_aviso=$(tail -1 "$A/registro.log")"
  return 0
}

case "$accion" in
  antes) hook_antes ;;
  despues) hook_despues ;;
  barrer) barrer "$1" ;;
  firmar) firmar_nube "$@" ;;
  estado) estado ;;
esac
exit 0
