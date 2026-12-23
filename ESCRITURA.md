# Ayudas de escritura en los `.tex`

Código: `extension/escritura.js` (funciones puras, probadas fuera de VS Code), `envolver` y `activarEscritura` en `extension/extension.js`,
`config/colores.json` (paleta de colores con significado) y `scripts/preambulo_resaltado.js`. Mantener este documento y el código a la vez.

**En la app TCEE** (desde el 7/12/2026): las mismas ayudas, en el modo LaTeX y en el LaTeX de un bloque de «Limpio»
(`app/ui/js/escritura.js`; `APP.md` §8). Carga `extension/escritura.js` tal cual, así que una regla cambiada aquí cambia en los dos
sitios; lo que en VS Code hacían el editor y sus sugerencias (la lista junto al cursor, los fragmentos con Tab, la hoja de atajos)
está escrito en la app. Si se cambia una regla de este documento, mirar también ese fichero y su prueba (`app/pruebas/ver_escritura.js`).
En la app, ⌃H, ⌃C y ⌘⌥U son atajos que se cambian en Ajustes › General › Atajos de teclado (de prueba; `APP.md` §19); ⌘B y ⌘I, no.

## Atajos

| Atajo (Mac) | Qué hace |
|---|---|
| ⌘B / ⌘I | Negrita / cursiva (ver abajo) |
| ⌃H | Resaltado amarillo `\hl{…}`, con la misma lógica que ⌘B |
| ⌘⌥U | Mayúsculas de la selección (o de la palabra del cursor) |
| ⌃C | Rodear la selección de color: `\textcolor{|}{selección}`, con la lista de colores abierta; al elegir el color, el cursor sale detrás. Con magenta, desde la 0.58.2, una nota para Claude en comentario (abajo) |
| ⌘⌥K | Ventana con todos los atajos del Panel TCEE; se cierra con Esc. También en la acción «Atajos» del panel |
| ⌘⌥N / ⌘⌥⇧N | Notas al pie (ver `NOTAS.md`) |
| ⌘⌥M | Panel de la fórmula (ver `FORMULAS.md`) |

En Windows/Linux: Ctrl+Alt+H, Ctrl+Alt+U, Ctrl+Alt+C, Ctrl+Alt+Shift+A.
Atajos cambiados tras probarlos en el Mac del usuario: ⌃⌘A abría la ventana de agentes de VS Code, ⌃⌘N abría una pestaña y ⌃U no hacía nada
(algo de su VS Code los captura antes). Se pasaron a ⌘⌥ + letra, como ⌘⌥M, que sí funcionaba.
En la ventana de atajos, el botón ⚙ de cada fila abre los atajos de VS Code filtrados por esa orden para cambiarlo; la ventana enseña
los atajos cambiados así (lee `keybindings.json` del usuario). Además hay un botón «⌨ Atajos» en la barra inferior al editar un `.tex`.
⌃H sustituye, solo en los `.tex`, al «borrar a la izquierda» de macOS.

La ventana de atajos se construye con los `keybindings` de `extension/package.json`, así que siempre está al día.
No muestra los de escritura (`$`). Intro ejecuta el atajo elegido.

## ⌘B, ⌘I y ⌃H

- **Sin selección, fuera de la orden**: escribe `\textbf{|}` con el cursor dentro.
- **Sin selección, dentro de un `\textbf{…}`**: el cursor sale detrás de la `}` para seguir escribiendo sin negrita.
- **Sin selección, dentro de un `\textbf{}` vacío**: se borra (casi siempre es un error).
  Si está dentro de varios grupos, sale del `\textbf` más cercano.
- **Selección de todo el contenido** (o de la orden completa): se quita la negrita.
- **Selección de una parte**: solo esa parte deja de ir en negrita (`\textbf{a}b\textbf{c}`).
  Si la selección corta un grupo `{ }` por la mitad, no se hace nada.
- **Selección fuera**: se envuelve.

## ⌘⌥U: mayúsculas

Pasa a mayúsculas el texto (con acentos y ñ), pero no:
- las órdenes (`\textbf` no pasa a `\TEXTBF`);
- las fórmulas `$…$`, `\(…\)`, `\[…\]`;
- los comentarios;
- el primer argumento de `\ref`, `\label`, `\cite`, `\textcolor`, `\href`, `\url`, `\begin`/`\end`, `\includegraphics`, `\imagenfit`…

## $ automático

- Sin selección y con espacio (o nada) a los dos lados: `$|$` con el cursor en medio.
- Con texto pegado delante o detrás (`a|b`), o tras `\`: un solo `$`.
- Si justo delante del cursor está el `$` de cierre: se pasa por encima.
- Con selección: `$selección$`. Si lo seleccionado ya es `$…$`, queda `$$…$$`.

Va en la tecla ⇧4, que es el `$` en los teclados español e inglés.

## \color → \textcolor{}{} y paleta

- Al escribir `\col…`, la primera sugerencia es `\color → \textcolor{color}{texto}`. Con Intro se escribe `\textcolor{}{}`,
  con el cursor en el primer `{}`, y se abre la lista de colores con su significado.
- En cuanto el color escrito (o elegido) es válido, el cursor salta al segundo `{}`; si ese texto ya está escrito (⌃C sobre una selección), sale detrás de la `}` final.
  Válidos: los de la paleta y los que `xcolor` conoce sin opciones (red, blue, gray, orange, violet…).
- La lista enseña solo los colores de la paleta, cada uno con su significado al lado.
  Los demás colores de `xcolor` siguen valiendo si se escriben a mano.
- Al pasar el ratón por el color también se ve su significado. Si no es un color válido (por ejemplo `yellos`), avisa de que dará error.
- En el editor, el texto de cada `\textcolor` se ve en su color.

Paleta (`config/colores.json`, se puede editar):

| Color | Significado |
|---|---|
| magenta | Indicación para Claude |
| red | Pendiente / OJO (nota tuya) |
| orange | Duda: dato por verificar |

Solo los colores recurrentes en la relación con Claude. Verde y gris se quitaron a petición del usuario, y el azul el 7/12/2026 (las notas
azules de los temas pasaron a rojo).

`red` conserva el uso que ya tenía en el temario: 220 marcas en 65 temas, del tipo «OJO», «Añadir…», «Poner título…».
Por eso las indicaciones para Claude van en `magenta`. Si fueran en rojo, las notas antiguas se confundirían con órdenes.

## \high → \hl{} (resaltado amarillo)

- Al escribir `\hig…` o `\hl`, la sugerencia `\highlight` escribe `\hl{}`. En el editor, el texto de `\hl{…}` lleva fondo amarillo.
- `\hl` es del paquete `soul`. Se añadió a los 145 preámbulos el 5 de octubre de 2026, con el visto bueno del usuario.
  Va justo debajo del último `\usepackage` del preámbulo, antes del bloque «Fija primero tus valores globales».
  Para temas nuevos, `scripts/preambulo_resaltado.js aplicar` lo añade en ese mismo sitio:

  ```
  \usepackage{soul}\sethlcolor{yellow}
  ```

  Probado en 3.A.1 con acentos, ñ, `\textbf`, `\textit` y `$x^2$` dentro: corta bien las líneas y no añade errores.
- Si se usa ⌃H en un tema sin el paquete, aparece un aviso.
- Probado de nuevo tras añadirlo, en 3.A.1 y 3.B.14: mismo número de errores y de páginas que antes.
- Límites de `soul`: dentro de `\hl{…}` no puede haber `\footnote`, `\eqblock` ni cambios de párrafo.

## Listas: \lnum, \la e Intro

- `\lnum` + Intro escribe una lista numerada y `\la` + Intro una alfabética, con el primer `\item` y el cursor detrás:

  ```
  \begin{lnum}
      \item |
  \end{lnum}
  ```
- Dentro de una lista (`lnum`, `la`, `itemize` o `enumerate`), Intro abre una línea nueva que ya empieza con `\item`, con la misma sangría.
- Intro en un `\item` vacío lo quita y saca el cursor de la lista, debajo del `\end{…}` (como en Word).
- No actúa:
  - dentro de unas llaves abiertas en el `\item`, como una `\footnote{…}` o un `\textbf{…}`;
  - en un entorno metido en la lista, como una fórmula;
  - con la lista de sugerencias abierta, dentro de un fragmento con Tab ni con varios cursores.

  En esos casos Intro funciona como siempre.
- Código: `enLista` y `finDeEntorno` en `escritura.js`. Intro es el comando `tcee.intro`, activo solo cuando `tcee.enLista` es cierto
  (se calcula al mover el cursor). No sale en la ventana de atajos.

## Notas para Claude: `%>` y `%>>` … `%<<` (desde la 0.58.2)

Una nota para Claude ya no es `\textcolor{magenta}{…}`, sino un **comentario con una marca al principio de la línea**. LaTeX salta
los comentarios en cualquier sitio (también dentro de `\footnote`, de un título o de una fórmula), así que el PDF sale igual y el tema
compila aunque queden notas. El `\textcolor{magenta}{…}` de varios párrafos rompía la compilación («Paragraph ended before
\@textcolor was complete»); en el editor de la app, además, su color se cortaba en la primera nota al pie. Código:
`extension/notasClaude.js` (lógica pura: la misma en VS Code, en la app y en la conversión de las notas antiguas). Prueba:
`extension/pruebas/notas_claude.js`, que además compila con TeX cada caso con la nota y sin ella y compara el DVI página a página.

| En el `.tex` | Qué es |
|---|---|
| `%> texto` | Una nota para Claude. Varias líneas `%>` seguidas son una sola nota. |
| `%>> instrucción` … `%<<` | Una zona: la instrucción vale para todo lo que hay entre las dos marcas (párrafos, títulos, fórmulas, notas al pie), que sí sale en el PDF. Las `%>` que siguen a la línea `%>>` continúan la instrucción. Una zona puede ir dentro de otra: cada `%<<` cierra la abierta más cercana. |

- Las marcas van **al principio de la línea**, con sangría si se quiere. Un `%>` a mitad de línea es un comentario corriente: ni se pinta
  ni lo busca Claude. `\%>` no es una nota.
- **⌃C y magenta, como siempre**: con texto seleccionado, una zona (`%>>` encima y `%<<` debajo, cada una en su línea); sin selección,
  una nota `%>` en el sitio del cursor. El cursor queda detrás de la marca, para escribir. Lo mismo al elegir magenta en la lista de
  colores de `\color` o al escribirlo a mano en `\textcolor{…}`. Los demás colores (rojo, naranja) no cambian: siguen siendo
  `\textcolor{…}{…}` y salen en el PDF. Qué colores van en comentario lo dice `config/colores.json` (campo `comentario`).
- **Cómo se parte una línea**, sin que cambie el PDF: si la nota cae al principio de la línea, va encima; al final, debajo; en medio, la
  línea se parte por un espacio (el salto de línea hace de espacio, o de nada detrás de una orden, como el espacio) o, en medio de una
  palabra o junto a un signo, con un `%` al final del trozo de delante, que junta los dos trozos. Nunca se parte el nombre de una orden
  (la nota va delante de la `\`; el final de una zona, detrás de la orden), la URL de un `\href` o un `\url` (detrás), un `\verb`, ni
  un comentario (la nota, debajo de la línea; el principio de una zona, delante de su `%`). Las líneas nuevas llevan la sangría de la
  suya; en un fichero con CRLF, CRLF.
- **Intro** al final de una línea `%>` o `%>>` sigue la nota en otra línea `%>`; en una `%>` vacía, la quita y el cursor pasa a la línea
  siguiente (se acaba la nota).
- **Cómo se ven**, en la app y en VS Code: las líneas de la nota, en magenta y con la etiqueta «Para Claude»; lo que hay dentro de una
  zona, con una raya magenta a la izquierda; una zona sin cerrar o un `%<<` de más, con aviso. Cuentan como notas magenta en la
  leyenda y al saltar de nota en nota.
- **Claude** las busca con `^\s*%>` (notas y zonas) y `^\s*%<<`. Las antiguas (`\textcolor{magenta}{…}`) se siguen reconociendo
  (pintadas, contadas y en el encargo de «Notas del tema con Claude») hasta que estén todas pasadas al formato nuevo.

**En VS Code** (Panel TCEE 0.58.2; `extension/notasClaudeVista.js`, con `notasClaude.js`; prueba `extension/pruebas/notas_claude_vscode.js`):
- En la lista de colores, magenta dice «Indicación para Claude · va en comentario, %>». Un ⌘Z deshace la nota y deja el
  `\textcolor{magenta}{…}` del paso intermedio, que ya no se convierte solo (otros dos ⌘Z vuelven al texto de antes). Con varios
  cursores a la vez no se convierte.
- Las líneas de nota y las marcas, en magenta (más claro con el tema oscuro), con «Para Claude», «Para Claude · zona» o «fin de la
  zona» al final de la línea; dentro de una zona, raya a la izquierda (doble, y con algo de fondo, si va dentro de otra); una zona
  sin su `%<<` o un `%<<` de más, en el color de aviso y subrayados. Cada nota deja una marca en la barra de desplazamiento. Con el
  ratón sobre una línea de marca: qué es y hasta qué línea llega su zona.
- Intro: en una línea de nota nunca añade `\item`, aunque esté en una lista (clave `tcee.enNotaClaude`).
- «Notas del tema con Claude» dice cuántas hay de cada formato («Notas para Claude en el tema: 5 (%> y %>>…%<<) y 2 antiguas en
  magenta») y cuántas están mal cerradas.
- El índice y el tiempo restante leen las notas como LaTeX (`lineasTeX` de `parser.js`): una nota que parte una palabra de un título
  no la parte en el índice; en `\modificaciones`, una nota aparte cuenta como nota pendiente (`PROGRESO.md`).

## Notas al pie: \footnote (en la app)

- En el modo *LaTeX* del editor de la app (desde la 0.57.6), `\fo` (o más letras de `\footnote`) sugiere `\footnote`, e Intro o Tab
  la escriben en varias líneas, como las demás (`NOTAS.md`), con la sangría del renglón:

```
… texto del párrafo.\footnote{%
    |
}
```

- Con el margen de notas a la vista, el cursor salta a su recuadro en el margen; si no hay margen (ventana estrecha o PDF abierto),
  se queda dentro de la nota, en su sitio. En VS Code, la sugerencia es la de LaTeX Workshop (`\footnote{}`).

## Citas textuales: \cita

```
\begin{cita}[Autor][Año][Obra]
    Texto de la cita.
\end{cita}
```

- Debajo, a la derecha: «AUTOR (Año), *Obra*». Los tres datos son opcionales; sin ninguno, no hay firma.
- `\cita` + Intro escribe `\begin{cita}[Autor][Año][Obra]` con el cursor en el texto de la cita.
  Tab pasa a «Autor», que queda seleccionado (lo que escribas lo sustituye); después a «Año» y a «Obra».
  Si un dato se deja sin cambiar, la palabra sale en el PDF a propósito, para ver lo que falta. En el editor se subraya con una línea ondulada.
- Si un corchete se deja vacío (`[]`), en el editor se ve en gris qué dato va. Esa pista no se escribe en el `.tex`.
- La definición (`\NewDocumentEnvironment{cita}{ O{} O{} O{} +b }`) está en los 145 temas, justo antes del bloque de listas.
  Se añadió el 6 de octubre de 2026 con el visto bueno del usuario; antes solo estaba en 3.A.19, y con dos datos.
  Las citas de 3.A.42, 3.B.2 y 3.B.3, que daban error, se reordenaron a [Autor][Año][Obra].
- El espacio entre autor y año es `\space`: con `~` (babel en castellano) salía «@» y dos errores.
