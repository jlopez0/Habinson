# Textos de Tragos y Puntos (fase 2)

Fecha: 2026-12-11. Rama `tragos`. Origen: `docs/superpowers/specs/2026-12-11-tragos-design.md`.
Solo propuesta de textos: no se ha tocado `lib/` ni `assets/`. Sustituye en lo que choque al glosario de `docs/MICROCOPY.md` (Fichas, Retos, Sorbos, "Pagan", "Cobran").

## 0. Antes de aplicar (para el implementador)

- **Centraliza** todos los textos de Tragos en `lib/core/consequences/` (p. ej. `consequence_texts.dart`). Ese prefijo ya está excluido en `test/no_alcohol_text_test.dart`, así la guardia sigue vigilando el resto de `lib/`. Los juegos (Carrera, Infiltrado, ¿De quién es?, Cifras, mazos) llaman a esas funciones y no escriben "trago" ni "beber" en su propio archivo.
- `assets/content/es/ayuda.json` **no puede** llevar "trago", "beb…" ni "alcohol" (lo prohíbe el test). La ayuda sigue neutra ("El modo elegido decide qué se juega") y el bloque de moderación de la sección 3.5 se pinta desde Dart (`how_to_play.dart`, que ya distingue con el flag), con el texto sacado de `lib/core/consequences/`.
- Los tests que buscan textos literales (`race_chips_test.dart`, `cup_screen_test.dart`, `prompt_deck_pay_test.dart`, etc.) se actualizan en el mismo commit.

## 1. Reglas de vocabulario

### 1.1 Qué es un trago
- Definición (una frase, siempre la misma): **"Un trago es un sorbo, no un vaso."**
- Sale en: descripción del modo, nota bajo `Boletos`, diálogo +18 y ayuda. No se repite en cada banner.
- Nunca: "chupito", "copa", "vaso entero", "de golpe", "fondo", "hasta el final", "aguantar", "el que más bebe", marcas de bebida.

### 1.2 Singular y plural
- Cifras siempre en número: `1 trago`, `3 tragos`, `10 tragos`. `1 punto`, `3 puntos`.
- En frases de reglas sin cifra: "le tocan tragos", "suma puntos".
- Género: "punto" es masculino. Ojo al cambiar desde "fichas": `cuántas → cuántos`, `las paga → los resta`.

### 1.3 Verbos por modo

| Acción | Tragos | Puntos | No usar |
|---|---|---|---|
| Ganar (acertar) | **reparte** ("Ana reparte 3 tragos") | **suma** ("Ana suma 3 puntos") | cobra, gana tragos |
| Perder (fallar) | **le toca(n)** ("A Luis le tocan 2 tragos o agua") | **resta** ("Luis resta 2 puntos") | paga, castigo, pierde tragos |
| Imperativo directo | **bebe** solo en la línea de quien tiene el móvil, y siempre con "o agua": "Bebe 2 tragos o agua" | — | "¡Bebe!", "a beber", "bebe más" |
| Cabecera de grupo | Reparten / Les toca | Suman / Restan | Cobran, Pagan |
| Nadie | A nadie le toca | Nadie resta | Nadie paga |

Criterio: en Tragos se prefiere "le toca" a "bebe" porque informa sin empujar. "Bebe" queda para una sola línea por pantalla como mucho.

### 1.4 La alternativa del agua
- Formato único: **`N tragos o agua`** (sin el `·` y sin "o reto"). Se lee como una sola frase: "Le tocan 3 tragos o agua".
- Mismo estilo, tamaño y color que la cifra: nada de gris, cursiva ni letra pequeña para "o agua". Si hay icono de bebida (`DrinkToken`), el de agua va al lado con el mismo tamaño.
- Lector de pantalla: "3 tragos o agua".

## 2. Etiquetas de interfaz

### 2.1 Selector de modo (`consequence_mode_selector.dart`)

| Elemento | Tragos | Puntos |
|---|---|---|
| Etiqueta | Tragos | Puntos |
| Descripción (1 línea) | Solo +18. Un trago es un sorbo y siempre vale agua. | Sin alcohol. Se suma y se resta por honor. |
| Título del bloque | Qué hay en juego (sin cambios) | igual |

### 2.2 Banner de consecuencia (`consequence_banner.dart`)

| Caso | Tragos | Puntos |
|---|---|---|
| Cantidad, Copa visible | `2 tragos o agua` | `−2 en la Copa` |
| Cantidad, sin Copa | `2 tragos o agua` | `−2 puntos` / `−1 punto` |
| Nota bajo el resultado (`cupNoteText`) | Ya cuenta en la Copa de la noche. | Puntos anotados en la Copa de la noche. |

### 2.3 Carrera (`race_texts.dart`, `race_widgets.dart`, `race_setup_screen.dart`)

| Dónde | Tragos | Puntos |
|---|---|---|
| Unidad (`chipsText`) | `1 trago` / `3 tragos` | `1 punto` / `3 puntos` |
| Rótulo del selector (`stakeCaption`) | tragos | puntos |
| Etiqueta accesible de la apuesta | `3 tragos` | `3 puntos` |
| Nota bajo `Boletos` (`stakeCapNote`) | Un trago es un sorbo. Siempre vale agua. | (nada) |
| Línea de moderación bajo la nota | Juega a tu ritmo. Nadie lleva la cuenta de nadie. | (nada) |
| Botón All-in | `All-in  ·  10 tragos` | `All-in  ·  10 puntos` |
| All-in accesible | All-in, 10 tragos o agua | All-in, 10 puntos |
| Nota del All-in (`allInCupNote`) | (nada) | Cada All-in vale 10 puntos (con Copa: En la Copa, cada All-in vale 10 puntos) |
| Botón tras la carrera (`whoPaysLabel`) | ¿A quién le toca? | Ver resultado |
| Cabecera de quien acierta | Reparten | Suman |
| Sello de quien acierta | REPARTE | SUMA |
| Título del boleto ganador | Ana reparte 3 tragos | Ana suma 3 puntos |
| Motivo (`betReasonText`) | Apostó a Oros / Apostó All-in a Oros | Apostó 3 puntos a Oros |
| Cabecera de quien falla | Les toca | Restan |
| Sello de quien falla | LE TOCA | RESTA |
| Línea de quien falla (`losersLine`) | `Les toca: Luis (3 tragos o agua)` | `Restan: Luis (−3)` |
| Nadie acierta | Nadie acertó. A cada uno le toca lo suyo, o agua. | Nadie acertó. Todos restan lo apostado. |
| Reparto del All-in (`allInShareText`) | Reparte 2 All-in · 10 tragos a cada persona, o agua | Reparte 2 All-in a 2 personas distintas |
| Ganador con All-in | Ana reparte 2 All-in (sin cambios) | igual |
| Destino de un All-in | Le reparte un All-in Luis (sin cambios) | igual |

**"Acertar gana el doble"** (interruptor de Reglas). El título cambia por modo para que se entienda sin contexto:

| | Tragos | Puntos |
|---|---|---|
| Título | Quien acierta reparte el doble | Quien acierta suma el doble |
| Subtítulo | Reparte el doble de tragos de los que apostó. | Suma el doble de lo que apostó. |
| Subtítulo con Copa visible | Reparte el doble de tragos de los que apostó. | Suma el doble en la Copa. |

Nota: hoy en Tragos quien acierta no reparte nada (solo con All-in). Estos textos dan por hecho que en Tragos **quien acierta reparte lo apostado** (por 2 con el doble), como ya hace `settleBets` con las fichas. Si no se cambia la lógica, el título de Tragos no tiene sentido. Ver dudas.

### 2.4 Aviso de pausa (no bloquea)
Sale una vez por ronda cuando el total de tragos de la ronda supera el umbral (lo decide Javier). Es un aviso con un solo botón; no impide seguir.

- Texto: **"Esta ronda ha ido fuerte. ¿Una pausa con agua?"**
- Botón: `Seguir`
- Lector de pantalla: el mismo texto.
- No se muestra el total ni quién ha bebido más.

### 2.5 Resto de juegos

| Dónde | Tragos | Puntos |
|---|---|---|
| Infiltrado, reglas (`_consequenceTail`) | si lo pilláis, le tocan 2 tragos; si se escapa, 1 a cada uno de los demás. Siempre vale agua. | si lo pilláis, resta 2 puntos; si se escapa, los demás restan 1 cada uno. |
| ¿De quién es? (autor pillado) | le toca 1 trago o agua | resta 1 punto |
| ¿De quién es? (fallan) | les toca 1 trago a cada uno, o agua | restan 1 punto cada uno |
| ¿De quién es? (sin mayoría) | le toca 1 trago o agua a todo el mundo, incluido el autor | resta 1 punto todo el mundo, incluido el autor |
| ¿De quién es? marcador | `+2` (sin unidad) | `+2 puntos` / `−1 punto` |
| Cifras, regla general | …a quien falla le tocan tragos, los que marque cada mecánica. Siempre vale agua. | …quien acierta suma puntos y quien falla los resta. Cada mecánica dice cuántos. |
| Cifras, cabeceras | Bien jugado / Les toca | Suman / Restan |
| Cifras, nadie | A nadie le toca esta ronda. | Nadie resta esta ronda. |
| Cifras, total | (sin unidad) | `+2 puntos` / `−1 punto` |
| Mazos, apuesta de la carta (`stakeHeadline`) | Por 2 tragos o agua | (nada) |
| Copa | — | Manda quien acaba con más puntos. · `+3 puntos` |
| Mesa (hasta la fase 4) | — | En la Mesa se juega a Puntos. · En la Mesa se juega a Puntos. Esta mesa empieza en Puntos. · nombre del modo: Puntos |

## 3. Moderación

Todas caben en dos líneas de móvil. Ninguna celebra, cuenta ni compara lo que bebe cada uno.

### 3.1 Bienvenida (`welcome_screen.dart`)
- Sello `+18` y título `Juega con responsabilidad` (sin cambios).
- Línea 1: **Nadie está obligado a beber. Siempre vale agua.**
- Línea 2: **Si bebes, no conduzcas.**
- Compilación sin alcohol (flag apagado): `Nadie está obligado a nada.` (una sola línea).

### 3.2 Al activar Tragos
Aviso breve (snackbar o línea bajo el selector) justo después de confirmar el +18 o de elegir Tragos:
- **Un trago es un sorbo y siempre vale agua. Si bebes, no conduzcas.**

### 3.3 Junto a la apuesta
Bajo la nota de `Boletos` en la Carrera y bajo el titular de apuesta en los mazos:
- **Juega a tu ritmo. Nadie lleva la cuenta de nadie.**

### 3.4 Agua con el mismo peso
Ver 1.4. Además, en el reparto de All-in y en "Les toca", el agua va en la misma línea y nunca se esconde tras un "ver más".

### 3.5 Ayuda (bloque fijo, solo en Tragos)
Bloque al final de "Cómo se juega", pintado desde Dart (no desde `ayuda.json`):
- Título: **Tragos con cabeza**
- Texto: **Un trago es un sorbo, no un vaso. Cada uno bebe a su ritmo o pide agua, sin explicaciones. Si bebes, no conduzcas.**

### 3.6 Créditos (`credits_screen.dart`)
- Tragos: `Solo para mayores de edad. Nadie está obligado a beber: cualquier trago se cambia por agua. Si bebes, no conduzcas.`
- Sin alcohol: sin cambios.

## 4. Diálogo +18 único

Sustituye a los dos diálogos actuales (`consequence_mode_selector.dart:39-56` y `level_chips.dart:24-40`). Mismo diálogo al elegir Tragos, al activar Atrevido y al empezar si hace falta.

- Título: **Solo para mayores de 18**
- Texto: **Esta parte incluye contenido adulto y tragos con alcohol. Actívala solo si todos los presentes tienen 18 años o más.**
- Segunda línea: **Sin confirmar, se juega a Puntos y sin el nivel Atrevido.**
- Botón principal: `Tengo 18 o más`
- Botón secundario: `Seguir sin +18` (pasa a Puntos; Atrevido queda apagado)

Sin "Cancelar": el botón secundario dice qué pasa.

## 5. Equivalencias (texto actual → texto nuevo)

| Archivo | Texto actual | Texto nuevo |
|---|---|---|
| `lib/core/consequences/consequence_mode_selector.dart:18` | Opcional y solo +18. Una ficha, un sorbo · o agua. | Solo +18. Un trago es un sorbo y siempre vale agua. |
| `consequence_mode_selector.dart:20` | Se juega por honor. Nadie cumple nada fuera de la app. | Sin alcohol. Se suma y se resta por honor. |
| `consequence_mode_selector.dart:40-52` | Diálogo "El modo Tragos es solo para mayores de edad…" · Cancelar | Diálogo único (sección 4) |
| `lib/core/consequences/consequence_banner.dart:29` | `−1 ficha` / `−$n fichas` | `−1 punto` / `−$n puntos` |
| `consequence_banner.dart:32` | `$n sorbos · o agua` | `$n tragos o agua` |
| `lib/core/consequences/consequences.dart:44` | Fichas anotadas en la Copa de la noche. | Puntos anotados en la Copa de la noche. |
| `lib/games/horse_race/race_texts.dart:12` y `domain/bets.dart:81` | `1 ficha` / `$n fichas` | `1 punto` / `$n puntos` (en Tragos, `1 trago` / `$n tragos`) |
| `race_texts.dart:26` | Reparte N All-in · 10 sorbos cada uno · o agua | Reparte N All-in · 10 tragos a cada persona, o agua |
| `race_texts.dart:39-40` | (En la Copa,) cada All-in vale 10 fichas | (En la Copa,) cada All-in vale 10 puntos |
| `race_texts.dart:53` | Cobran / Aciertan | Suman / Reparten |
| `race_texts.dart:58-59` | Ana cobra 3 fichas / Ana acierta | Ana suma 3 puntos / Ana reparte 3 tragos |
| `race_texts.dart:75` | Pagan / Les toca | Restan / Les toca |
| `race_texts.dart:81-88` | Pagan: Ana (−2) / Les toca: Ana (2 sorbos · o agua) | Restan: Ana (−2) / Les toca: Ana (2 tragos o agua) |
| `race_texts.dart:97-98` | Nadie acertó. Pagan todos. / Nadie acertó. Les toca a todos · o agua. | Nadie acertó. Todos restan lo apostado. / Nadie acertó. A cada uno le toca lo suyo, o agua. |
| `race_texts.dart:102` | ¿Quién paga? / ¿A quién le toca? | Ver resultado / ¿A quién le toca? |
| `race_texts.dart:108` | Cada vaso, un sorbo · o agua | Un trago es un sorbo. Siempre vale agua. |
| `race_texts.dart:114, 118` | fichas / sorbos | puntos / tragos |
| `race_texts.dart:122-123` | All-in, 10 fichas / All-in, 10 sorbos, o agua | All-in, 10 puntos / All-in, 10 tragos o agua |
| `race_texts.dart:127-128` | All-in · 10 fichas / All-in · 10 sorbos | All-in · 10 puntos / All-in · 10 tragos |
| `race_widgets.dart:109-123` | COBRA / ACIERTA / PAGA / LE TOCA | SUMA / REPARTE / RESTA / LE TOCA |
| `race_setup_screen.dart:190-194` | Acertar gana el doble · Quien acierta suma el doble en la Copa / Acertar vale el doble de lo apostado | Por modo, ver 2.3 |
| `lib/app/app_icons.dart:457` | `1 sorbo` / `$value sorbos` | `1 trago` / `$value tragos` (mover el texto a `core/consequences/`) |
| `lib/games/infiltrado/ui/infiltrado_setup_screen.dart:26` | paga 2 fichas; … los demás pagan 1 cada uno. | resta 2 puntos; … los demás restan 1 cada uno. |
| `infiltrado_setup_screen.dart:28` | le tocan 2 sorbos; … Siempre o agua. | le tocan 2 tragos; … Siempre vale agua. |
| `lib/games/de_quien_es/de_quien_es_texts.dart:8, 14, 20` | paga 1 ficha / pagan 1 ficha cada uno / paga 1 ficha todo el mundo… | resta 1 punto / restan 1 punto cada uno / resta 1 punto todo el mundo… |
| `de_quien_es_texts.dart:9, 15, 21` | …1 sorbo · o agua… | …1 trago o agua… (ver 2.5) |
| `de_quien_es_result_screen.dart:31` | `$n ficha` / `$n fichas` | `$n punto` / `$n puntos` |
| `lib/games/cifras/cifras_texts.dart:57` | …suma fichas y quien falla las paga. Cada mecánica dice cuántas. | …suma puntos y quien falla los resta. Cada mecánica dice cuántos. |
| `cifras_texts.dart:59` | …le tocan sorbos… Siempre hay agua. | …le tocan tragos… Siempre vale agua. |
| `cifras_texts.dart:194-198, 214` | Suman / Pagan / Nadie paga esta ronda. | Suman / Restan / Nadie resta esta ronda. |
| `cifras_texts.dart:237` | ficha / fichas | punto / puntos |
| `lib/games/prompt_deck/prompt_deck_logic.dart:52` | Por N sorbo(s) · o agua | Por N trago(s) o agua |
| `lib/games/prompt_deck/level_chips.dart:25-37` | Diálogo de Atrevido · Cancelar | Diálogo único (sección 4) |
| `lib/app/cup_screen.dart:40, 66` | ficha / fichas · Manda quien acaba con más fichas. | punto / puntos · Manda quien acaba con más puntos. |
| `lib/core/mesa/mesa_texts.dart:34, 64, 125` | …a Fichas… / Fichas | …a Puntos… / Puntos |
| `lib/app/welcome_screen.dart:103` | Nadie está obligado a beber | Ver 3.1 (dos líneas) |
| `lib/app/credits_screen.dart:212-213` | …cualquier trago se puede cambiar por un vaso de agua. | Ver 3.6 |
| `assets/content/es/ayuda.json` trivia, geografia | Aquí no se apuntan fichas. | Aquí no se apuntan puntos. |
| `ayuda.json` abecedario | No suma fichas: es solo para repasar. | No suma puntos: es solo para repasar. |
| `ayuda.json` copa | La Copa cuenta en fichas, sea cual sea el modo… | La Copa cuenta en puntos, sea cual sea el modo… |
| `ayuda.json` carrera, consejo | Activa «Acertar gana el doble»… | Activa el doble en Reglas y acertar valdrá el doble de lo apostado. (No cita el interruptor: su nombre cambia con el modo.) |
| `ayuda.json` quien-es-mas-probable, yo-nunca | …y siempre vale agua. | Sin cambios (no nombra tragos; pasa el test) |

Se mantienen: "Juega con responsabilidad", "Qué hay en juego", "All-in", "Revancha", "Le reparte un All-in X", "Bien jugado", los sonidos y dibujos "fichas" de Créditos (cambian en la fase 3 con el icono).

## 6. Glosario nuevo (sustituye entradas de `MICROCOPY.md`)

| Término | Uso | No usar |
|---|---|---|
| **Tragos** | Modo por defecto, solo con +18. Un trago es un sorbo | sorbos, chupito, copa, castigo |
| **Puntos** | Modo sin alcohol y unidad de la Copa | fichas, créditos |
| **Reparte** | Quien acierta en Tragos | cobra |
| **Suma / Resta** | Ganar y perder en Puntos | cobra, paga |
| **Le toca** | Quien pierde en Tragos, siempre con "o agua" | paga, bebe sin "o agua", castigo |
| **o agua** | Alternativa, mismo peso que los tragos | o reto, `· o agua` en gris |
