#!/bin/bash
# Prueba de scripts/autoria.sh (autoría automática, main/AUTORIA.md) en un temario de juguete, fuera del de verdad.
#   bash main/scripts/prueba_autoria.sh            → casos uno a uno (incluido el choque del 27/11/2026)
#   bash main/scripts/prueba_autoria.sh --carga    → además, varias sesiones de Claude, el usuario guardando, VS Code ocupando
#                                                    el índice y Sincronizar, todo a la vez; luego comprueba cada guardado
# Si existe original-awk (el awk de macOS), lo usa en lugar del awk del sistema.
set -u
ORIG="$(cd "$(dirname "$0")" && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/autoria-prueba.XXXXXX")"
TCEE="$W/Mis Documentos/TCEE"      # con espacio, como puede estar en el Mac
TEM="$TCEE/temario"; AU="$TEM/.git/autoria"
H="$TCEE/main/scripts/autoria.sh"
mkdir -p "$TCEE/main/scripts" "$W/bin"
cp "$ORIG/autoria.sh" "$ORIG/autoria_anterior.sh" "$TCEE/main/scripts/"
if command -v original-awk >/dev/null; then ln -s "$(command -v original-awk)" "$W/bin/awk"; export PATH="$W/bin:$PATH"; echo "(awk de macOS: original-awk)"; fi
[ -n "${PRUEBA_CONSERVAR:-}" ] && echo "(carpeta de la prueba: $W)" || trap 'rm -rf "$W"' EXIT

fallos=0
ok() { printf '  ✓ %s\n' "$1"; }
mal() { printf '  ✗ %s\n' "$1"; fallos=$((fallos + 1)); }
comprueba() { if eval "$2"; then ok "$1"; else mal "$1"; [ -n "${3:-}" ] && eval "$3"; fi; }
g() { git -C "$TEM" "$@"; }
json_esc() { local s="$1"; s="${s//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\n'/\\n}"; s="${s//$'\t'/\\t}"; printf '%s' "$s"; }
# gancho FASE EVENTO HERRAMIENTA SESION ID ARGUMENTO [CWD] [AGENTE]
gancho() {
  local fase="$1" ev="$2" herr="$3" ses="$4" id="$5" arg="$6" cwd="${7:-$TCEE}" ag="${8:-}" ti
  if [ "$herr" = Bash ]; then ti="{\"command\":\"$(json_esc "$arg")\",\"description\":\"prueba\"}"
  else ti="{\"file_path\":\"$(json_esc "$arg")\",\"old_string\":\"a \\\"b\\\"\",\"new_string\":\"c\"}"; fi
  printf '{"session_id":"%s","transcript_path":"/x/t.jsonl","cwd":"%s","permission_mode":"default","hook_event_name":"%s","tool_name":"%s","tool_input":%s,"tool_use_id":"%s"%s}\n' \
    "$ses" "$(json_esc "$cwd")" "$ev" "$herr" "$ti" "$id" "${ag:+,\"agent_id\":\"$ag\"}" | CLAUDE_PROJECT_DIR="$TCEE" bash "$H" "$fase"
}
antes_edit() { gancho antes PreToolUse Edit "$1" "$2" "$TEM/$3"; }
despues_edit() { gancho despues PostToolUse Edit "$1" "$2" "$TEM/$3"; }
toca() { antes_edit "$1" "$2" "$3"; despues_edit "$1" "$2" "$3"; }   # otra edición de Claude que no cambia nada (solo dispara los ganchos)
antes_bash() { gancho antes PreToolUse Bash "$1" "$2" "$3" "${4:-$TCEE}" "${5:-}"; }
despues_bash() { gancho despues PostToolUse Bash "$1" "$2" "$3" "${4:-$TCEE}" "${5:-}"; }
# el usuario guarda en VS Code (como el panel: escribe y firma)
# (marca antes de escribir, escribe y firma; RETRASO_PANEL: lo que tarda el panel en firmar tras la escritura)
usuario_guarda() {
  mkdir -p "$(dirname "$TEM/$1")"; mkdir -p "$AU"; printf '%s\t%s\n' "$1" "$(date +%s)" >> "$AU/guardando.tsv"
  printf '%s' "$2" > "$TEM/$1"; [ -n "${RETRASO_PANEL:-}" ] && sleep "$RETRASO_PANEL"
  printf '%s\t%s\t%s\tvscode\n' "$(g hash-object -- "$1")" "$1" "$(date +%s)" >> "$AU/usuario.tsv"
}
escribe() { mkdir -p "$(dirname "$TEM/$1")"; printf '%s' "$2" > "$TEM/$1"; }   # sin firma (Claude con una orden, o fuera de VS Code)
autor() { g log -1 --format='%an' -- "$1"; }
asunto() { g log -1 --format='%s' -- "$1"; }
en_head() { [ "$(g rev-parse -q --verify "HEAD:$1" 2>/dev/null)" = "$(g hash-object -- "$1")" ]; }
limpio() { [ -z "$(g status --porcelain)" ] && g diff --cached --quiet; }
# autor del commit que dejó en RUTA la versión HUELLA
autor_de() { local c; for c in $(g rev-list HEAD -- "$2"); do [ "$(g rev-parse -q --verify "$c:$2" 2>/dev/null)" = "$1" ] && { g log -1 --format=%an "$c"; return; }; done; echo "(ninguno)"; }

# ---------------------------------------------------------------- temario de juguete
mkdir -p "$TEM"; g init -q -b main 2>/dev/null || g init -q
g config user.name marceloortegar; g config user.email marcelo@example.com
for t in 3.A.38 3.A.39; do mkdir -p "$TEM/Ejercicio-3/Parte-A/$t/Img" "$TEM/Ejercicio-3/Parte-A/$t/Code"; done
for t in 3.B.37 3.B.10; do mkdir -p "$TEM/Ejercicio-3/Parte-B/$t/Img"; done
for t in 3.A.38 3.A.39; do seq 1 200 | sed "s/^/línea $t /" > "$TEM/Ejercicio-3/Parte-A/$t/main.tex"; echo "print(1)" > "$TEM/Ejercicio-3/Parte-A/$t/Code/fig.py"; printf 'PNG1' > "$TEM/Ejercicio-3/Parte-A/$t/Img/vieja.png"; done
for t in 3.B.37 3.B.10; do seq 1 50 | sed "s/^/línea $t /" > "$TEM/Ejercicio-3/Parte-B/$t/main.tex"; done
printf '.build/\n*.pdf\n' > "$TEM/.gitignore"
g add -A; g commit -q -m "inicio"
A39=Ejercicio-3/Parte-A/3.A.39; A38=Ejercicio-3/Parte-A/3.A.38; B37=Ejercicio-3/Parte-B/3.B.37; B10=Ejercicio-3/Parte-B/3.B.10

echo "1. Sistema anterior (sin el panel nuevo): todo como hasta ahora"
escribe "$A39/main.tex" "$(cat "$TEM/$A39/main.tex"; echo nota del usuario)"
antes_edit s0 e0 "$B37/main.tex"
comprueba "guarda lo pendiente a nombre del usuario, con el mensaje de siempre" '[ "$(asunto "$A39/main.tex")" = "Marcelo: cambios propios, guardados antes de una acción de Claude (3.A.39)" ]'
CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer x; comprueba "«barrer» deja que Sincronizar guarde como siempre (código 10)" '[ $? -eq 10 ]'
CLAUDE_PROJECT_DIR="$TCEE" bash "$H" firmar "$TEM/$A39/main.tex" 2>/dev/null; comprueba "«firmar» avisa de que hay que guardar a mano (código 3)" '[ $? -eq 3 ]'
comprueba "«estado» dice el sistema" '[ "$(CLAUDE_PROJECT_DIR="$TCEE" bash "$H" estado)" = modo=anterior ]'
# el fallo que motiva el sistema nuevo, reproducido con el anterior
antes_bash s39 v1 "python3 quitar.py $A39/main.tex"
escribe "$A39/main.tex" "$(sed '1,10d' "$TEM/$A39/main.tex")"
despues_bash s39 v1 "python3 quitar.py $A39/main.tex"
antes_edit s37 v2 "$B37/main.tex"
comprueba "(sistema anterior) lo quitado con una orden acaba a nombre del usuario: es el fallo del 27/11" '[ "$(autor "$A39/main.tex")" = marceloortegar ]'

mkdir -p "$AU"; echo automatico > "$AU/modo"
echo "2. El usuario guarda en VS Code (firma el panel)"
usuario_guarda "$B37/main.tex" "$(cat "$TEM/$B37/main.tex"; echo escrito por el usuario)"
toca s1 e1 "$A39/main.tex"
comprueba "se guarda a su nombre" '[ "$(autor "$B37/main.tex")" = marceloortegar ] && en_head "$B37/main.tex"'
comprueba "mensaje «cambios propios»" '[ "$(asunto "$B37/main.tex")" = "Marcelo: cambios propios (3.B.37)" ]'

echo "3. Claude edita con Edit; antes había un cambio sin firmar (fuera de VS Code) en ese mismo fichero"
escribe "$A39/main.tex" "$(cat "$TEM/$A39/main.tex"; echo retoque fuera de VS Code)"
antes_edit s1 e2 "$A39/main.tex"
comprueba "lo que había antes, a nombre del usuario" '[ "$(autor "$A39/main.tex")" = marceloortegar ] && en_head "$A39/main.tex"'
escribe "$A39/main.tex" "$(sed 's/línea 3.A.39 150$/línea 150 corregida por Claude/' "$TEM/$A39/main.tex")"
despues_edit s1 e2 "$A39/main.tex"
comprueba "la edición, a nombre de Claude" '[ "$(autor "$A39/main.tex")" = Claude ] && en_head "$A39/main.tex"'
comprueba "mensaje «edición de main.tex»" '[ "$(asunto "$A39/main.tex")" = "Claude: edición de main.tex (3.A.39)" ]'
comprueba "índice compartido al día y nada pendiente" 'limpio' 'g status --porcelain; g diff --cached --stat'

echo "4. El 27/11: Claude quita 100 líneas con una orden; antes de que su gancho termine, pasa el de otra sesión"
base4="$(g rev-parse HEAD)"
antes_bash s39 b1 "python3 quitar.py $A39/main.tex"
escribe "$A39/main.tex" "$(sed '20,119d' "$TEM/$A39/main.tex")"
toca s37 x1 "$B37/main.tex"      # gancho «antes» de la sesión del 3.B.37 (con el sistema anterior, se lo llevaba como del usuario)
comprueba "el gancho de la otra sesión no se lleva el cambio del 3.A.39" '! en_head "$A39/main.tex"'
( mkdir "$AU/cerrojo" && echo "$$ $(hostname -s 2>/dev/null || hostname) $(date +%s) antes" > "$AU/cerrojo/dueno"; sleep 1.5; rm -rf "$AU/cerrojo" ) &   # la sesión del 3.B.37 tiene el turno
sleep 0.2
despues_bash s39 b1 "python3 quitar.py $A39/main.tex"      # espera su turno en vez de rendirse
wait
comprueba "las 100 líneas quitadas, a nombre de Claude" '[ "$(autor "$A39/main.tex")" = Claude ] && en_head "$A39/main.tex"'
comprueba "mensaje «cambios hechos con una orden»" '[ "$(asunto "$A39/main.tex")" = "Claude: cambios hechos con una orden (3.A.39)" ]'
comprueba "desde entonces, nada del 3.A.39 a nombre del usuario" '[ -n "$(g log --format=%an "$base4..HEAD" -- "$A39")" ] && [ -z "$(g log --format=%an "$base4..HEAD" -- "$A39" | grep -vx Claude)" ]'

echo "5. Orden de Claude que crea, cambia y borra figuras"
antes_bash s39 b2 "cd $A39/Code && python3 fig.py"
escribe "$A39/Code/fig.py" "print(2)"; escribe "$A39/Img/nueva.png" "PNG2"; rm -f "$TEM/$A39/Img/vieja.png"
despues_bash s39 b2 "cd $A39/Code && python3 fig.py"
comprueba "figura nueva y código, de Claude" '[ "$(autor "$A39/Img/nueva.png")" = Claude ] && [ "$(autor "$A39/Code/fig.py")" = Claude ]'
comprueba "el borrado también se guarda" '! g cat-file -e "HEAD:$A39/Img/vieja.png" 2>/dev/null'
comprueba "mensaje «figuras y código de figuras»" '[ "$(asunto "$A39/Img/nueva.png")" = "Claude: figuras y código de figuras (3.A.39)" ]'

echo "6. El usuario guarda en VS Code mientras Claude ejecuta una orden"
antes_bash s39 b3 "python3 largo.py"
escribe "$A39/Code/fig.py" "print(3)"
usuario_guarda "$B37/main.tex" "$(cat "$TEM/$B37/main.tex"; echo otra frase del usuario)"
despues_bash s39 b3 "python3 largo.py"
comprueba "lo de la orden, de Claude" '[ "$(autor "$A39/Code/fig.py")" = Claude ] && en_head "$A39/Code/fig.py"'
comprueba "lo guardado por el usuario, suyo" '[ "$(autor "$B37/main.tex")" = marceloortegar ] && en_head "$B37/main.tex"'

echo "7. Un cambio sin firmar anterior a la orden, en el mismo fichero que cambia la orden"
escribe "$A38/main.tex" "$(cat "$TEM/$A38/main.tex"; echo frase escrita fuera de VS Code)"
v_usuario="$(g hash-object -- "$A38/main.tex")"
antes_bash s38 c1 "python3 añadir.py"
escribe "$A38/main.tex" "$(cat "$TEM/$A38/main.tex"; echo subsección de KEYNES escrita por Claude)"
v_claude="$(g hash-object -- "$A38/main.tex")"
despues_bash s38 c1 "python3 añadir.py"
comprueba "la versión de antes, del usuario" '[ "$(autor_de "$v_usuario" "$A38/main.tex")" = marceloortegar ]'
comprueba "la de la orden, de Claude" '[ "$(autor_de "$v_claude" "$A38/main.tex")" = Claude ]'

echo "8. «git commit» a mano en el temario: bloqueado; lo demás, no"
bloquea() { antes_bash s8 "k$RANDOM" "$1" "${2:-$TCEE}" 2>"$W/err"; [ $? -eq 2 ] && grep -q "Autoría automática" "$W/err"; }
pasa() { antes_bash s8 "k$RANDOM" "$1" "${2:-$TCEE}" 2>/dev/null; [ $? -eq 0 ]; }
comprueba "git -C temario add -A && git -C temario commit" 'bloquea "git -C temario add -A && git -C temario commit --author=\"Claude <noreply@anthropic.com>\" -m \"x\""'
comprueba "cd temario && git commit -am" 'bloquea "cd temario && git commit -am arreglo"'
comprueba "git -C \"\$CLAUDE_PROJECT_DIR/temario\" commit" 'bloquea "git -C \"\$CLAUDE_PROJECT_DIR/temario\" commit -m x"'
comprueba "en dos líneas (cd y luego git commit)" 'bloquea "cd temario
git add Img/x.png
git commit -m figura"'
comprueba "desde dentro del temario: git commit" 'bloquea "git commit -m x" "$TEM/$A39"'
comprueba "git -C main commit: no" 'pasa "git -C main commit -m \"cambios en temario\""'
comprueba "git -C temario log: no" 'pasa "git -C temario log --oneline -5"'
comprueba "echo con git commit dentro: no" 'pasa "echo \"git -C temario commit\""'
comprueba "cd temario && cd ../main && git commit: no" 'pasa "cd temario && cd ../main && git commit -m x"'
rm -f "$AU"/fotos/s8+*

echo "9. Orden cancelada (sin gancho «después»): la cierra la siguiente herramienta de la misma sesión"
antes_bash s9 d1 "python3 cancelada.py"
escribe "$B10/main.tex" "$(cat "$TEM/$B10/main.tex"; echo a medias)"
toca s9 d2 "$A39/main.tex"
comprueba "lo que dejó la orden cancelada, de Claude" '[ "$(autor "$B10/main.tex")" = Claude ] && en_head "$B10/main.tex"'

echo "10. Dos sesiones: una orden en marcha cambia un fichero y otra sesión va a editar ese mismo fichero"
antes_bash sA f1 "python3 todos_los_temas.py"
escribe "$B10/main.tex" "$(cat "$TEM/$B10/main.tex"; echo preámbulo cambiado por la orden)"
antes_edit sB f2 "$B10/main.tex"
comprueba "no se lo lleva el usuario (apareció con la orden en marcha)" '[ "$(autor "$B10/main.tex")" = Claude ]'
despues_edit sB f2 "$B10/main.tex"
despues_bash sA f1 "python3 todos_los_temas.py"
comprueba "y no queda nada pendiente" 'limpio'

echo "11. Subagentes de una misma sesión con órdenes a la vez"
antes_bash sP h1 "python3 a.py" "$TCEE" ag1
antes_bash sP h2 "python3 b.py" "$TCEE" ag2
escribe "$A38/Code/fig.py" "print('ag1')"
antes_bash sP h3 "ls" "$TCEE" ag2      # otra herramienta del subagente 2: no cierra la foto del 1
despues_bash sP h3 "ls" "$TCEE" ag2
escribe "$A38/Img/ag1.png" "PNG-ag1"   # el subagente 1 sigue escribiendo
despues_bash sP h1 "python3 a.py" "$TCEE" ag1
despues_bash sP h2 "python3 b.py" "$TCEE" ag2
comprueba "todo lo del subagente 1, de Claude" '[ "$(autor "$A38/Img/ag1.png")" = Claude ] && [ "$(autor "$A38/Code/fig.py")" = Claude ]'

echo "12. Claude desde la nube: firmar"
escribe "$B10/Img/nube.png" "PNG-nube"
( cd "$TCEE" && bash main/scripts/autoria.sh firmar "temario/$B10/Img/nube.png" )
toca s12 n1 "$A39/main.tex"
comprueba "se guarda a nombre de Claude en el siguiente gancho" '[ "$(autor "$B10/Img/nube.png")" = Claude ]'
comprueba "mensaje «desde la nube»" '[ "$(asunto "$B10/Img/nube.png")" = "Claude: cambios hechos desde la nube (3.B.10)" ]'

echo "13. VS Code tiene ocupado el índice (index.lock) al guardar"
touch "$TEM/.git/index.lock"
antes_edit s13 i1 "$A39/main.tex"
escribe "$A39/main.tex" "$(cat "$TEM/$A39/main.tex"; echo con el índice ocupado)"
despues_edit s13 i1 "$A39/main.tex"
comprueba "el guardado se hace igual" '[ "$(autor "$A39/main.tex")" = Claude ] && en_head "$A39/main.tex"'
rm -f "$TEM/.git/index.lock"
toca s13 i2 "$B37/main.tex"
comprueba "y el índice se pone al día en el siguiente turno" 'limpio' 'g status --porcelain'

echo "14. El turno: espera a quien lo tiene y rompe el de un proceso que ya no existe"
sleep 30 & vivo=$!
mkdir "$AU/cerrojo"; echo "$vivo $(hostname -s 2>/dev/null || hostname) $(date +%s) prueba" > "$AU/cerrojo/dueno"
( sleep 1; kill $vivo ) &
escribe "$A39/main.tex" "$(cat "$TEM/$A39/main.tex"; echo esperando turno)"
t0=$(date +%s); antes_edit s14 t1 "$A39/main.tex"; despues_edit s14 t1 "$A39/main.tex"; t1=$(date +%s)
comprueba "esperó y guardó (en $((t1 - t0)) s)" '[ "$(autor "$A39/main.tex")" = marceloortegar ] && [ $((t1 - t0)) -ge 1 ] && [ ! -d "$AU/cerrojo" ]'
mkdir "$AU/cerrojo"; echo "999999 otra-maquina $(( $(date +%s) - 120 )) prueba" > "$AU/cerrojo/dueno"
toca s14 t2 "$B37/main.tex"
comprueba "cerrojo viejo de otra máquina: roto" '[ ! -d "$AU/cerrojo" ] && grep -q "cerrojo abandonado" "$AU/registro.log"'

echo "15. Nombres con espacios y acentos"
usuario_guarda "$A38/Img/Gráfico 1.png" "PNG-usuario"
antes_bash s15 a1 "python3 graficos.py"
escribe "$A38/Img/Gráfico 2.png" "PNG-claude"
despues_bash s15 a1 "python3 graficos.py"
comprueba "el del usuario, suyo; el de la orden, de Claude" '[ "$(autor "$A38/Img/Gráfico 1.png")" = marceloortegar ] && [ "$(autor "$A38/Img/Gráfico 2.png")" = Claude ]'

echo "16. Write crea un fichero en una carpeta nueva; un Edit que falla no firma nada"
antes_edit s16 w1 "$B37/Code/nuevo/fig.py"
escribe "$B37/Code/nuevo/fig.py" "print('nuevo')"
despues_edit s16 w1 "$B37/Code/nuevo/fig.py"
comprueba "el fichero nuevo, de Claude" '[ "$(autor "$B37/Code/nuevo/fig.py")" = Claude ]'
escribe "$B37/main.tex" "$(cat "$TEM/$B37/main.tex"; echo usuario fuera de VS Code)"
gancho despues PostToolUseFailure Edit s16 w2 "$TEM/$B37/main.tex"
comprueba "tras un Edit fallido, el cambio sigue sin firmar (no es de Claude)" '! en_head "$B37/main.tex"'

echo "17. Firma del usuario que llega tarde (el panel tarda 0,6 s en firmar): el gancho la espera"
antes_bash s17 r1 "python3 algo.py"
escribe "$A39/Code/fig.py" "print(17)"
( RETRASO_PANEL=0.6 usuario_guarda "$B10/main.tex" "$(cat "$TEM/$B10/main.tex"; echo guardado tardío)" ) &
sleep 0.1
despues_bash s17 r1 "python3 algo.py"; wait
comprueba "el guardado del usuario, suyo" '[ "$(autor "$B10/main.tex")" = marceloortegar ]'
t0=$(date +%s%N); antes_bash s17 r2 "python3 otra.py"; escribe "$A39/Code/fig.py" "print(170)"; despues_bash s17 r2 "python3 otra.py"; t1=$(date +%s%N)
comprueba "sin marca del panel no espera (la orden tardó $(( (t1 - t0) / 1000000 )) ms en guardarse)" '[ $(( (t1 - t0) / 1000000 )) -lt 1200 ] && [ "$(autor "$A39/Code/fig.py")" = Claude ]'

echo "18. Borrado hecho por el usuario en VS Code durante una orden"
antes_bash s18 z1 "python3 algo.py"
rm -f "$TEM/$A38/Img/ag1.png"; printf -- '-\t%s\t%s\tvscode\n' "$A38/Img/ag1.png" "$(date +%s)" >> "$AU/usuario.tsv"
despues_bash s18 z1 "python3 algo.py"
comprueba "borrado a nombre del usuario" '! g cat-file -e "HEAD:$A38/Img/ag1.png" 2>/dev/null && [ "$(g log -1 --format=%an -- "$A38/Img/ag1.png")" = marceloortegar ]'

echo "19. Sincronizar («barrer»)"
escribe "$B37/main.tex" "$(cat "$TEM/$B37/main.tex"; echo sin firma y sin orden)"
usuario_guarda "$B10/main.tex" "$(cat "$TEM/$B10/main.tex"; echo firmado)"
antes_bash s19 y1 "python3 sigue_en_marcha.py"
escribe "$A39/Img/en_marcha.png" "PNG-en-marcha"
CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer "2026-12-06 18:00"; r=$?
comprueba "termina bien (código 0)" '[ $r -eq 0 ]'
comprueba "lo no firmado: «Cambios del …», del usuario" '[ "$(asunto "$B37/main.tex")" = "Cambios del 2026-12-06 18:00 (3.B.37)" ] && [ "$(autor "$B37/main.tex")" = marceloortegar ]'
comprueba "lo firmado por el usuario: «cambios propios»" '[ "$(asunto "$B10/main.tex")" = "Marcelo: cambios propios (3.B.10)" ]'
comprueba "lo de la orden en marcha: de Claude" '[ "$(autor "$A39/Img/en_marcha.png")" = Claude ]'
comprueba "la orden en marcha sigue con foto (rehecha)" '[ -f "$AU/fotos/s19+y1" ]'
comprueba "todo guardado e índice igual que HEAD" 'limpio' 'g status --porcelain'
escribe "$A39/Img/en_marcha2.png" "PNG-en-marcha-2"
despues_bash s19 y1 "python3 sigue_en_marcha.py"
comprueba "lo que la orden hizo después de Sincronizar, también de Claude" '[ "$(autor "$A39/Img/en_marcha2.png")" = Claude ]'

echo "19b. Sincronizar llega entre la escritura de un Edit y su gancho «después»"
antes_edit s19b q1 "$B37/main.tex"
escribe "$B37/main.tex" "$(cat "$TEM/$B37/main.tex"; echo escrito por Edit)"
CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer "2026-12-06 18:05" >/dev/null 2>&1
comprueba "lo escrito por Edit no se lo lleva el usuario" '[ "$(autor "$B37/main.tex")" = Claude ]'
despues_edit s19b q1 "$B37/main.tex"
comprueba "y queda todo guardado" 'limpio'
antes_edit s19b q2 "$B37/Code/nueva/fig2.py"
escribe "$B37/Code/nueva/fig2.py" "print('write')"
CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer "2026-12-06 18:06" >/dev/null 2>&1
despues_edit s19b q2 "$B37/Code/nueva/fig2.py"
comprueba "también un fichero nuevo en una carpeta nueva (Write)" '[ "$(autor "$B37/Code/nueva/fig2.py")" = Claude ]'

echo "20. Avisos"
comprueba "ningún «no se pudo guardar» en el registro" '! grep -q "no se pudo guardar" "$AU/registro.log" 2>/dev/null' 'cat "$AU/registro.log"'
comprueba "sin fotos olvidadas ni turno tomado" '[ -z "$(ls "$AU/fotos")" ] && [ ! -d "$AU/cerrojo" ]' 'ls -la "$AU/fotos"'

echo "22. Sincronizar de verdad (con un GitHub de juguete): cada cambio sube con su autor"
REM="$W/github"; mkdir -p "$REM"
git clone -q --bare "$TEM" "$REM/temario.git"; g remote add origin "$REM/temario.git" 2>/dev/null || g remote set-url origin "$REM/temario.git"
g fetch -q origin; g branch -q -u origin/"$(g rev-parse --abbrev-ref HEAD)" 2>/dev/null
cp "$ORIG/sincronizar_todo.sh" "$TCEE/main/scripts/"; mkdir -p "$TCEE/main/config" "$TCEE/main/scripts/idiomas"; : > "$TCEE/main/config/tcee.code-snippets"
printf '#!/bin/bash\necho "ESTADO=al día"\n' > "$TCEE/main/scripts/idiomas/descargar_paquete.sh"
git init -q --bare "$REM/main.git"; git -C "$TCEE/main" init -q; git -C "$TCEE/main" add -A; git -C "$TCEE/main" -c user.name=x -c user.email=x@x commit -q -m main
git -C "$TCEE/main" remote add origin "$REM/main.git"; git -C "$TCEE/main" push -q -u origin HEAD 2>/dev/null
printf '[url "%s/"]\n\tinsteadOf = https://github.com/OposicionTCEE/\n[user]\n\tname = marceloortegar\n\temail = marcelo@example.com\n' "$REM" > "$W/gitconfig"
usuario_guarda "$B10/main.tex" "$(cat "$TEM/$B10/main.tex"; echo antes de sincronizar)"
escribe "$B37/main.tex" "$(cat "$TEM/$B37/main.tex"; echo sin firma)"
escribe "$A39/Img/desde_nube.png" "PNG-nube-2"; ( cd "$TCEE" && bash main/scripts/autoria.sh firmar "temario/$A39/Img/desde_nube.png" )
salida_sinc="$(cd "$TCEE" && GIT_CONFIG_GLOBAL="$W/gitconfig" bash main/scripts/sincronizar_todo.sh 2>&1)"
comprueba "Sincronizar sube el temario" 'printf "%s" "$salida_sinc" | grep -q "Subidos a GitHub:.*temario"' 'printf "%s\n" "$salida_sinc"'
r() { git -C "$REM/temario.git" log -1 --format="$1" -- "$2"; }
comprueba "en GitHub: lo firmado por el usuario, suyo («cambios propios»)" '[ "$(r %s "$B10/main.tex")" = "Marcelo: cambios propios (3.B.10)" ] && [ "$(r %an "$B10/main.tex")" = marceloortegar ]'
comprueba "en GitHub: lo no firmado, «Cambios del …», del usuario" 'r %s "$B37/main.tex" | grep -q "^Cambios del .* (3.B.37)$" && [ "$(r %an "$B37/main.tex")" = marceloortegar ]'
comprueba "en GitHub: lo firmado desde la nube, de Claude" '[ "$(r %an "$A39/Img/desde_nube.png")" = Claude ]'
comprueba "y en el Mac no queda nada pendiente" 'limpio'

# ================================================================ carga
if [ "${1:-}" = --carga ] || [ "${1:-}" = --carga-dura ]; then
  DURA=""; [ "$1" = --carga-dura ] && DURA=1   # Sincronizar sin parar, huecos más largos entre escribir y firmar, panel lento
  echo "21. Carga: 4 sesiones de Claude, el usuario, VS Code y Sincronizar a la vez"
  inicio="$(g rev-parse HEAD)"; VERDAD="$W/verdad.tsv"; : > "$VERDAD"; PARAR="$W/parar"
  apunta() { printf '%s\t%s\t%s\n' "$(g hash-object -- "$2" 2>/dev/null || echo -)" "$2" "$1" >> "$VERDAD"; }
  sesion() {   # sesion N: alterna Edit y órdenes sobre su tema
    local n="$1" i t f="Ejercicio-3/Parte-A/3.A.4$1/main.tex" img
    mkdir -p "$TEM/Ejercicio-3/Parte-A/3.A.4$n/Img"
    for i in $(seq 1 14); do
      if [ $((i % 2)) -eq 0 ]; then
        antes_edit "c$n" "e$i" "$f"; escribe "$f" "sesión $n edición $i $RANDOM"; apunta Claude "$f"
        [ -n "$DURA" ] && sleep "0.$((RANDOM % 4))"
        despues_edit "c$n" "e$i" "$f"
      else
        antes_bash "c$n" "b$i" "python3 orden_$i.py"
        img="Ejercicio-3/Parte-A/3.A.4$n/Img/f$i.png"; escribe "$img" "PNG $n $i $RANDOM"; apunta Claude "$img"
        sleep "0.$((RANDOM % 4))"
        escribe "$f" "sesión $n orden $i $RANDOM"; apunta Claude "$f"
        despues_bash "c$n" "b$i" "python3 orden_$i.py"
      fi
    done
  }
  usuario() { local i f; for i in $(seq 1 25); do f="Ejercicio-3/Parte-B/3.B.1$((i % 3))/main.tex"; RETRASO_PANEL="0.${DURA:+$((RANDOM % 3))}0$((RANDOM % 10))" usuario_guarda "$f" "usuario $i $RANDOM"; apunta marceloortegar "$f"; sleep "0.$((RANDOM % 5))"; done; }
  vscode() { while [ ! -f "$PARAR" ]; do ( set -C; : > "$TEM/.git/index.lock" ) 2>/dev/null && { sleep 0.03; rm -f "$TEM/.git/index.lock"; }; sleep 0.1; done; }
  vscode & pv=$!
  sesion 1 & s1=$!; sesion 2 & s2=$!; sesion 3 & s3=$!; sesion 4 & s4=$!; usuario & pu=$!
  if [ -n "$DURA" ]; then
    rb=0; while kill -0 $s1 2>/dev/null || kill -0 $s2 2>/dev/null || kill -0 $s3 2>/dev/null || kill -0 $s4 2>/dev/null; do
      CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer "carga" 2>>"$W/barrer.err" || rb=1; nb=$((${nb:-0} + 1)); sleep 0.7; done
    echo "    Sincronizar se ejecutó $nb veces durante la carga"
  else
    sleep 3; CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer "carga" 2>"$W/barrer.err"; rb=$?
  fi
  wait $s1 $s2 $s3 $s4 $pu; touch "$PARAR"; wait $pv
  CLAUDE_PROJECT_DIR="$TCEE" bash "$H" barrer "final"
  comprueba "Sincronizar a mitad de la carga terminó bien" '[ $rb -eq 0 ]' 'cat "$W/barrer.err"'
  comprueba "al final no queda nada pendiente y el índice está al día" 'limpio' 'g status --porcelain | head'
  # cada guardado desde el inicio de la carga: cada versión, a nombre de quien la escribió
  malos=0; total=0; desconocidas=0
  for c in $(g rev-list --reverse "$inicio..HEAD"); do
    a="$(g log -1 --format=%an "$c")"
    while IFS="$(printf '\t')" read -r st ruta; do
      total=$((total + 1))
      if [ "$st" = D ]; then h=-; else h="$(g rev-parse "$c:$ruta")"; fi
      quien="$(awk -F'\t' -v h="$h" -v r="$ruta" '$1 == h && $2 == r { print $3 }' "$VERDAD" | tail -1)"
      if [ -z "$quien" ]; then desconocidas=$((desconocidas + 1)); echo "    ? $c $ruta ($a): versión que nadie apuntó"
      elif [ "$quien" != "$a" ]; then malos=$((malos + 1)); echo "    ✗ $(g log -1 --format='%h %s' "$c"): $ruta es de $quien, guardado como $a"; fi
    done < <(g diff-tree --no-commit-id -r --name-status --no-renames "$c")
  done
  echo "    $(g rev-list --count "$inicio..HEAD") guardados, $total versiones de ficheros comprobadas"
  comprueba "ninguna versión a nombre de quien no la escribió" '[ $malos -eq 0 ] && [ $desconocidas -eq 0 ]'
  comprueba "ningún «no se pudo guardar»" '! grep -q "no se pudo guardar" "$AU/registro.log" 2>/dev/null' 'grep "no se pudo" "$AU/registro.log"'
  grep -c . "$AU/registro.log" 2>/dev/null | sed 's/^/    líneas en el registro de avisos: /'
fi

echo
if [ "$fallos" -eq 0 ]; then echo "Todo bien."; else echo "FALLOS: $fallos"; fi
[ "$fallos" -eq 0 ]
