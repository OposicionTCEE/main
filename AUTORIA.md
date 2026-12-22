# Autoría de los cambios del temario

Quién hizo cada cambio de un tema (el usuario o Claude) y cuándo queda registrado en git, sin escribir nada a mano. No hay recuadro en
el PDF: la información está en git y se consulta con las herramientas que ya existen.

Desde la versión **0.58 del panel** (6/12/2026) la autoría es **automática**: cada versión de un fichero se *firma* al escribirse y se
guarda a nombre de quien la firmó, aunque trabajen a la vez varias sesiones de Claude. Hasta entonces (y en un Mac sin el panel 0.58,
o con el ajuste apagado) funciona el **sistema anterior** (apartado 6), que fallaba justo en ese caso.

## 1. Cómo se ve

- **VS Code**: con el tema abierto, la vista **Línea de tiempo** (abajo en la barra del Explorador) lista cada guardado con su autor
  (`marceloortegar` o `Claude`) y su hora. Al pulsar uno se ve qué cambió.
- **GitHub**: en el fichero del tema, botón **History**.
- El registro es fiable desde el **14/10/2026 a las 14:07**, después del guardado `87ead33` del repositorio `temario`: la
  sincronización en la que llegó al Mac este programa de guardado. Lo anterior figura a nombre del usuario aunque lo escribiera Claude,
  porque antes todo lo subía «Sincronizar»; en concreto, `87ead33` incluye el trabajo de Claude en 3.B.35 (scripts de `Code/`, figuras
  y `main.tex`), hecho con el hook ya configurado pero sin el programa en el Mac.
- **Excepción conocida** (del 14/10 hasta que se instale el panel 0.58): con varias sesiones de Claude a la vez, parte de lo escrito por
  Claude figura a nombre del usuario (y, con menos frecuencia, al revés). Ejemplos comprobados: `471cc4f53` (27/11, 100 líneas quitadas del
  3.A.39 por Claude) y `0d0439f1f` (27/11, la subsección de KEYNES del 3.A.38). No se corrige: habría que reescribir la historia.

**Punto de partida (14/10/2026, 14:07)**
- **Empiezan como Claude** (temas ya trabajados con Claude): 3.A.30, 3.A.31, 3.B.15, 3.B.17, 3.B.33, 3.B.35, 4.B.12 y de 4.B.15 a 4.B.25.
- **Empiezan como el usuario**: todos los demás.

## 2. Cómo funciona (sistema automático)

**La idea**: el sistema anterior *adivinaba* («lo que esté sin guardar es del usuario»); este *sabe*, porque cada versión lleva una
firma desde que se escribe. La firma es la huella de git del contenido exacto del fichero: si cambia una letra, cambia la huella.

**Quién firma**
1. **Claude con Edit, Write o NotebookEdit** → el gancho de Claude Code (`scripts/autoria.sh`), al terminar la herramienta.
2. **Claude con una orden** (Bash: un script, una figura, quitar líneas de golpe) → el gancho hace una **foto** de lo pendiente antes de la
   orden y, al terminar, lo que cambió desde la foto es de Claude, salvo lo que el usuario guardó en VS Code en ese rato. El agente no
   tiene que hacer nada.
3. **El usuario en VS Code** → el panel (`extension/autoria.js`) firma cada guardado (también el autoguardado, la fusión al guardar y
   *Nueva nota*) y lo que crea, renombra o borra en el Explorador de VS Code (por ejemplo, una imagen arrastrada a `Img/`). Justo antes de
   que VS Code escriba deja una marca: si el gancho ve un cambio sin firma de un fichero con marca reciente, espera a la firma (hasta 1,5 s).
4. **Claude desde la nube** (puente con el Mac) → `bash main/scripts/autoria.sh firmar <ficheros>` (apartado 3).
5. **El usuario en el Editor de la app TCEE** (desde la 0.56) → la envoltura (`FirmaAutoria`, `app/mac/Visor/GuardarTemas.swift`)
   firma igual que el panel: la marca en `guardando.tsv` justo antes de escribir y, en cuanto lo nuevo está en el tema, la firma en `usuario.tsv` (huella de
   git, ruta dentro del temario en NFC, fecha y origen `app`, que el gancho guarda pero no mira). Solo si `modo` dice `automatico`
   (con el sistema anterior no hace falta).

**Lo que nadie ha firmado** (por ejemplo, un cambio hecho fuera de VS Code): si apareció mientras una herramienta de Claude estaba en
marcha (hay una foto abierta que no lo tenía), es de Claude; si no, del usuario, como en el sistema anterior.

**Cuándo se guarda en git**: en cada gancho (antes y después de cada herramienta de Claude) se guarda todo lo pendiente que tenga firma;
lo que no la tiene se queda pendiente hasta que se sepa de quién es (lo decide la siguiente herramienta que toque ese fichero o
*Sincronizar*). Los guardados se hacen **por turnos** (un cerrojo propio: si está ocupado, se espera) y **con la versión exacta** de cada
fichero en un índice temporal, sin pasar por el índice compartido: ni se pisan entre sesiones ni fallan porque git esté ocupado
(`index.lock`). El índice compartido (el que miran VS Code y `git status`) se pone al día después, reintentando si está ocupado.

**Sincronizar** guarda primero con estas mismas reglas (`autoria.sh barrer`); lo que queda sin firma y sin herramienta de Claude en
marcha va a nombre del usuario con el mensaje de siempre («Cambios del …»). Si una sesión de Claude cambia algo justo entre ese guardado y
la descarga de GitHub, lo guarda otra vez y reintenta.

**Mensajes de los guardados**
- `Marcelo: cambios propios (3.B.37)` — lo que firmó el usuario (o lo suyo por presunción, antes de que Claude toque ese fichero).
- `Cambios del 2026-12-06 18:00 (3.B.37)` — lo que quedaba sin firma al sincronizar.
- `Claude: edición de main.tex (3.A.39)` — Edit/Write; `Claude: cambios hechos con una orden (3.A.39)` — una orden;
  `Claude: figuras y código de figuras (3.A.39)` — una orden que solo cambió `Img/` y `Code/`;
  `Claude: cambios hechos desde la nube (3.A.39)` — firmado con `autoria.sh firmar`.

**Activación**: el panel 0.58 escribe `temario/.git/autoria/modo` (`automatico`, o `anterior` si el ajuste *Autoría automática* de Ajustes
está apagado). Sin ese fichero, el gancho llama al sistema anterior, intacto en `scripts/autoria_anterior.sh`. Las entradas del gancho en
`TCEE/.claude/settings.json` no cambian.

**Ficheros** (en `temario/.git/autoria/`, que no viaja con git): `modo`; `claude.tsv` (firmas de Claude: huella, ruta, fecha, origen);
`usuario.tsv` (firmas del panel y, desde la 0.56, del Editor de la app, con origen `app`); `guardando.tsv` (marcas del panel y de la app); `fotos/` (una por herramienta de Claude en marcha: lo pendiente al
empezar); `cerrojo/` (el turno); `registro.log` (avisos: turno no conseguido, índice ocupado, commit a mano bloqueado…). Para ver cómo
está: `bash main/scripts/autoria.sh estado`.

## 3. Reglas para Claude

- **Nunca `git commit` a mano en el temario**. El gancho guarda solo, y bloquea el intento con un aviso: un commit a mano se llevaría
  también los cambios pendientes de otras sesiones y del usuario. Tampoco hace falta `git add`.
- **El texto de los temas se cambia con las herramientas de edición** (Edit, Write); un script solo si el encargo lo exige
  (por ejemplo, el mismo cambio en varios temas). En los dos casos la autoría es automática.
- **Desde la nube** (puente con el Mac): después de escribir en el temario,
  `bash ~/mnt/TCEE/main/scripts/autoria.sh firmar temario/Ejercicio-3/Parte-A/3.A.39/main.tex …` (rutas absolutas o relativas a la
  carpeta desde la que se lanza). Lo guarda el siguiente gancho del Mac o *Sincronizar*. Ningún `git` de escritura en el temario desde el
  puente (git no puede borrar allí sus ficheros de bloqueo).
- **No se reescribe la historia de git** (`rebase`, `commit --amend`, `reset` de lo ya guardado) **ni se sube nada** (`push`): sube el
  usuario con «Sincronizar».
- Si el gancho **no** bloquea un commit a mano y `autoria.sh estado` dice `modo=anterior`, manda el sistema anterior: apartado 6.

## 4. Límites conocidos

- Un cambio hecho **fuera de VS Code y del Editor de la app** (Finder, otro programa) no lleva firma: va a nombre del usuario, salvo que coincida con una
  herramienta de Claude en marcha, y entonces a nombre de Claude (sobre todo, imágenes copiadas a `Img/` con Finder mientras Claude
  trabaja; con el sistema anterior pasaba lo mismo con las imágenes).
- Una **orden cancelada** (sin gancho «después») se reparte cuando esa misma sesión usa otra herramienta, al sincronizar o, como mucho,
  a las 3 horas.
- Si **dos sesiones editan el mismo fichero** en el mismo instante, o el usuario guarda un fichero justo mientras un script de Claude lo
  reescribe, parte de un cambio puede quedar con el autor del otro.
- Nada de esto pierde texto: solo afecta a quién figura como autor.

## 5. Pruebas

- `bash main/scripts/prueba_autoria.sh`: casos uno a uno en un temario de juguete (incluido el choque del 27/11, reproducido también con el
  sistema anterior para ver que la prueba lo detecta), el bloqueo de commits a mano y Sincronizar de verdad con un GitHub de juguete.
  Usa el `awk` de macOS (`original-awk`) si está instalado.
- `--carga`: cuatro sesiones de Claude (ediciones y órdenes), el usuario guardando con firma tardía, «VS Code» ocupando el índice y
  Sincronizar, todo a la vez; luego comprueba el autor de cada versión de cada guardado. `--carga-dura`: además, Sincronizar sin parar y
  huecos largos entre escribir y firmar.
- `node main/extension/pruebas/autoria.js`: el panel (huella igual a la de git, marcas, firmas, rutas con acentos, crear, renombrar y
  borrar) y el panel con el gancho a la vez.

## 6. Sistema anterior (hasta el panel 0.57) y por qué se cambió

`scripts/autoria_anterior.sh`: **antes** de cada herramienta de Claude, todo lo pendiente del temario se guardaba a nombre del usuario
(«lo de Claude se guarda siempre al instante»); **después**, lo de Claude a su nombre (con Edit/Write, el fichero editado; con Bash, solo
`Img/` y `Code/`). Con una sola sesión era cierto. Con varias a la vez sobre la misma carpeta, no: lo pendiente podía ser un cambio que otra
sesión de Claude acababa de hacer, y además los guardados compartían el índice de git sin turnos, así que fallaban sin avisar
(`index.lock`) y el cambio acababa a nombre del usuario en el siguiente gancho. El 27/11 (16:36–16:42), con tres sesiones a la vez, hubo 18
guardados: 8 a nombre de Claude y 10 a nombre del usuario.

**Regla de entonces para Claude** (solo si sigue activo): si un script cambia un `.tex`, guardarlo a su nombre en **la misma orden** que el
script, solo con sus ficheros: `… && git -C temario add -- <ficheros> && git -C temario commit --author="Claude <noreply@anthropic.com>" -m "…" -- <ficheros>`.
Un reintento en una orden nueva llega siempre tarde: el gancho «antes» de esa orden ya lo habrá guardado a nombre del usuario.

## 7. Instalación del hook (una vez por Mac)

El hook es configuración de Claude Code y lo da de alta el usuario (Claude no puede modificar su propia configuración). En VS Code:
**Archivo › Abrir…**, carpeta `TCEE/.claude` (oculta: en la ventana de abrir, ⌘⇧. muestra los ficheros ocultos).

- Si **no existe** `settings.json`, se crea con este contenido:

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Edit|Write|NotebookEdit|Bash",
        "hooks": [ { "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/main/scripts/autoria.sh\" antes", "timeout": 30 } ] }
    ],
    "PostToolUse": [
      { "matcher": "Edit|Write|NotebookEdit|Bash",
        "hooks": [ { "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/main/scripts/autoria.sh\" despues", "timeout": 30 } ] }
    ],
    "PostToolUseFailure": [
      { "matcher": "Edit|Write|NotebookEdit|Bash",
        "hooks": [ { "type": "command", "command": "bash \"$CLAUDE_PROJECT_DIR/main/scripts/autoria.sh\" despues", "timeout": 30 } ] }
    ]
  }
}
```

- Si **ya existe** (por ejemplo, con los permisos), se añade el bloque `"hooks": { … }` de arriba dentro de las llaves principales,
  separado de lo anterior por una coma.

Claude Code relee el fichero al guardarlo; si no se nota, basta cerrar y abrir Claude Code. Para comprobarlo: en el panel de Claude Code,
**Customize › Hooks** muestra los hooks cargados. El sistema automático no necesita nada más: lo enciende el panel 0.58.
