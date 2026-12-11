# Habinson: microcopy con voz propia

Fecha: 2026-11-24. Rama `diseno-alma`. Origen: `docs/DISENO_ALMA.md`, sección (e), idea 1.
Solo propuesta: no se ha tocado `lib/`. Lo que no aparece en las tablas se queda como está.

> **D35 (2026-12-11): Tragos y Puntos.** Ya no hay "fichas" ni Retos. Los modos son **Tragos** (por defecto con +18 confirmado) y **Puntos** (sin alcohol). Manda la sección "Tragos y Puntos" de abajo y el glosario de la casa; las tablas antiguas que dicen Fichas, Retos, Sorbos, "Pagan" o "Cobran" son historial. Fuente completa: `docs/research/textos_tragos.md`; textos en `lib/core/consequences/consequence_texts.dart`.

## Voz de la casa

- Casa de apuestas de hipódromo de los años 30, de noche. Castellano de España, adulto y cómplice. Humor seco.
- Frases cortas. Botones de 1 a 3 palabras. Como mucho un signo de exclamación por pantalla, y nunca en cadena.
- Nada de "¡Genial!", "¡Ups!", "¡Vaya!" ni tono de asistente. La casa no se disculpa ni anima: constata.
- Sin emoji en los textos (los iconos los pone la zona de diseño). Donde había un emoji dentro de una cadena, se quita del texto nuevo.
- Nada de beber, tragos ni agua fuera del modo Tragos y de `lib/core/consequences/` (`test/no_alcohol_text_test.dart`, D35). `assets/content/es` no nombra el alcohol. Nada de "previa", "ronda" en el sentido de copas, "brindis" ni similares.
- Longitud: cada texto nuevo cabe en ±20 % del actual, salvo donde se indica.

Columna "Test": si pone un archivo, ese test busca el texto literal y hay que actualizarlo en el mismo commit.

## Menú y registro

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `app/home_screen.dart:35` | Juegos para la previa | Se abre la noche | Lema de la casa; además "previa" remite a beber | |
| `app/home_screen.dart:63` | Añade jugadores | Forma la cuadra | Cuadra = grupo de jugadores (glosario) | |
| `games/horse_race/horse_race_module.dart:18` | Apuesta por un palo y que gane el mejor caballo | Elige palo, suelta fichas y que corra tu caballo | Introduce "fichas" desde el menú | |
| `games/infiltrado/infiltrado_module.dart:19` | Todos saben la palabra menos uno | Todos saben la palabra. Uno, no | Más seco, mismo dato | |
| `games/trivia/trivia_module.dart:18` | Cultura general en 4 opciones | Cuatro opciones, una buena | Rima con "Dos opciones, ninguna buena" | |
| `games/abecedario/abecedario_module.dart:17` | Adivina la palabra de cada letra | Una palabra por letra, de la A a la Z | Más concreto (+16 %) | |
| `games/registry.dart:21` | Señala al más probable | Señalad sin piedad | Cómplice, plural de grupo | |
| `games/registry.dart:26` | A la de tres, todos señalan. El más señalado pierde una ficha | A la de tres, todos señalan. Al más señalado le toca lo que diga la carta (2026-11-26, opción C) | Neutro en los tres modos: en Sorbos no se dice "paga" | |
| `games/registry.dart:37` | A la de tres, todos eligen. La minoría pierde una ficha | A la de tres, todos eligen. Defended vuestra elección (2026-11-26: ya no paga nadie) | Frase de la casa (+11 %) | |
| `games/registry.dart:49` | Quien lo haya hecho, pierde una ficha | Quien lo haya hecho, que lo confiese (2026-11-26, opción C) | Yo nunca ya no resta ni paga fichas | |

Se mantienen: títulos de juego, "Dos opciones, ninguna buena", ("Confiesa… o paga" pasa a "Aquí se confiesa todo"), "Banderas, capitales, siluetas y mapas", tooltip "Ajustes".

## Trivia y Geografía

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `games/trivia/ui/trivia_result_screen.dart:19` | ¡Perfecto! 🧠 | Pleno | Término de apuestas; sin emoji ni exclamación | |
| `games/trivia/ui/trivia_result_screen.dart:20` | ¡Gran nivel! | Gran carrera | Voz de hipódromo | |
| `games/trivia/ui/trivia_result_screen.dart:21` | Nada mal | En el podio | Antes "Colocado": jerga de hípica pero también de intoxicación (lista negra anti-alcohol). Ver `docs/decisions.md` 2026-11-25 | |
| `games/trivia/ui/trivia_result_screen.dart:22` | A seguir practicando | Hoy no era tu carrera | Resultado con carácter, sin sermón | |
| `games/geography/ui/geo_result_screen.dart:25-28` | ¡Perfecto! 🌍 / ¡Gran nivel! / Nada mal / A seguir practicando | Pleno / Gran carrera / En el podio / Hoy no era tu carrera | Mismo criterio que Trivia | |
| `games/geography/ui/geo_result_screen.dart:45` | 🏆 ¡Nuevo récord! | Nuevo récord | El trofeo lo pone el icono; sobra la exclamación | |
| `games/trivia/ui/trivia_result_screen.dart:15` y `geo_result_screen.dart:19` | No hay ninguna partida | Aquí no hay partida | Más corto y natural | |
| `games/trivia/ui/trivia_result_screen.dart:59` | Otra partida | Otra vuelta | Un solo verbo para repetir en los juegos de preguntas | |
| `games/geography/ui/geo_result_screen.dart:76` | Otra vez | Otra vuelta | Igual | |
| `games/trivia/ui/trivia_result_screen.dart:66` | FALLADAS | FALLOS | Igual que Geografía | |
| `games/trivia/ui/trivia_result_screen.dart:79` | Respondiste: ${m.given} | Dijiste: ${m.given} | Igual que Geografía (`geo_result_screen.dart:144`) | |

Se mantienen: "Jugar · N preguntas", "1 / 10", "¿Salir de la partida?", "Seguir", "Salir", "Ver resultado", "Siguiente", "Ni idea", "Fallé", "Acerté", "Comprobar", "Cambiar ajustes", "Tu récord", "Sin respuesta", la línea de fuente de Open Trivia DB y todos los errores de carga.

## Infiltrado

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `games/infiltrado/ui/infiltrado_setup_screen.dart:112-114` | Todos reciben la misma palabra menos el infiltrado, que solo conoce la categoría. Debatid y votad: si lo pilláis, pierde 2 fichas; si se escapa, los demás pierden 1 cada uno. | Todos reciben la misma palabra salvo el infiltrado, que solo sabe la categoría. Debatid y votad: si lo pilláis, paga 2 fichas; si se escapa, los demás pagan 1 cada uno. | "Pagar"; mismas cifras | |
| `infiltrado_setup_screen.dart:94` | Cargando palabras… | Barajando palabras… | Voz de mesa | |
| `infiltrado_setup_screen.dart:122` | Añade jugadores para empezar. | Forma la cuadra para empezar. | Cuadra | |
| `infiltrado_setup_screen.dart:187` | ${n} palabras disponibles | ${n} palabras en el mazo | Voz de mesa | |
| `infiltrado_setup_screen.dart:196` | Volver a empezar con todas | Barajar todas de nuevo | Más corto; mismo efecto (recupera las usadas) | |
| `infiltrado_setup_screen.dart:206` | Sin temporizador | Sin reloj | Cabe mejor en el segmento | |
| `ui/infiltrado_reveal_screen.dart:150` | No conoces la palabra. Disimula y averigua cuál es. | No sabes la palabra. Escucha, disimula y adivínala. | Más directo | |
| `ui/infiltrado_reveal_screen.dart:171` | Da pistas sin decirla. Cuidado: el infiltrado escucha. | Da pistas sin decirla. El infiltrado tiene la oreja puesta. | Humor seco | |
| `ui/infiltrado_vote_screen.dart:207` | Pasar a votar | A votar | Botón de 2 palabras | |
| `ui/infiltrado_vote_screen.dart:226-227` | Cada uno da una pista sobre la palabra sin decirla. Descubrid quién no la conoce. | Una pista por cabeza, sin decir la palabra. Descubrid quién va de farol. | Mismo giro que la ayuda ("ir de farol") | |
| `ui/infiltrado_result_screen.dart:123` | No lo sé | Ni idea | Igual que Geografía | |
| `ui/infiltrado_result_screen.dart:137` | Que los demás no miren. | Los demás, mirad a otro lado. | Más vivo | |
| `ui/infiltrado_result_screen.dart:175` | Empate en la votación: nadie fue acusado. | Empate a votos: nadie se sienta en el banquillo. | Humor seco (+15 %) | |
| `ui/infiltrado_result_screen.dart:176` | Acusasteis a ${x}, pero era inocente. | Acusasteis a ${x}, pero pasaba por allí. | Humor seco | |
| `ui/infiltrado_result_screen.dart:178` | ${x} estaba pillado, pero adivinó la palabra y gana igualmente. | ${x} estaba cazado, pero adivinó la palabra y gana igualmente. | Variación; mismo resultado | |
| `ui/infiltrado_result_screen.dart:180` | Acusasteis a ${x} y era infiltrado. | Acusasteis a ${x} y era el infiltrado. Buen ojo. | Resultado con carácter | |
| `ui/infiltrado_widgets.dart:183` | No hay ninguna partida en curso. | Nadie está disimulando ahora mismo. | Vacío con gracia | `infiltrado_screens_test.dart` |
| `ui/infiltrado_widgets.dart:190` | Preparar una partida | Preparar partida | Botón más corto | |

Se mantienen (algunos fijados por test): "Elige al menos 3 jugadores", "Repartir roles", "Pasa el móvil a", "Eres el infiltrado", "LA PALABRA", "¡Empate!", "Última oportunidad", "¡Lo habéis pillado!", "¡Acertó la palabra!", "El infiltrado se escapa", "Fichas anotadas en la Copa de la noche.", "Otra ronda", "Ver la Copa", "Confirmar voto", "Voto secreto: pasa el móvil a".

## Carrera

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `games/horse_race/ui/race_setup_screen.dart:95` | Añade jugadores para apostar.\nEscribe un nombre abajo y toca «Añadir». | Sin jugadores no hay apuestas.\nEscribe un nombre abajo y toca «Añadir». | Vacío con gracia; misma instrucción | `race_chips_test.dart` (`textContaining('Añade jugadores para apostar.')`) |
| `race_setup_screen.dart:117` | Palo y fichas | Boletos | Cada fila es el boleto de un jugador | |
| `race_setup_screen.dart:185` | Elige quién apuesta | Haced vuestras apuestas | Frase de la casa. +21 %: el botón ocupa todo el ancho y cabe | `race_chips_test.dart` |
| `ui/race_result_screen.dart:159` | 🎉 Ganan | Cobran | Pareja natural de "Pagan"; el icono va aparte | |
| `ui/race_result_screen.dart:171` | chipsLine('Ganan', …) | chipsLine('Cobran', …) | Igual que la cabecera | `race_chips_test.dart` ("Ganan: Ana (+3)") |
| `ui/race_result_screen.dart:174` | 💸 Pagan | Pagan | Solo se quita el emoji del texto | |
| `ui/race_result_screen.dart:193` | Nadie acertó. ¡Todos pagan! | Nadie acertó. Pagan todos. | Seco, sin exclamación | `race_chips_test.dart` |
| `ui/race_result_screen.dart:319` | ${name} gana ${chipsText(n)} | ${name} cobra ${chipsText(n)} | Coherente con "Cobran" | `race_chips_test.dart` ("Ana gana 3 fichas") |
| `ui/race_result_screen.dart:93` | No hay ninguna carrera terminada | Aún no ha cruzado nadie la meta | Vacío con gracia | |
| `ui/race_stats_screen.dart:53` | Aún no hay carreras | Pista sin estrenar | Vacío con gracia | |
| `ui/race_screen.dart:745` | 🏆 ¡GANA! | ¡GANA! | Solo se quita el emoji; el trofeo es icono | |

Se mantienen: "Carrera de caballos", "¿Quién apuesta?", "¡A correr!", "Revancha", "Cambiar apuestas", "¿Quién paga?", "Toca el mazo", "Mazo agotado: se baraja de nuevo", "¡Obstáculo! X retrocede", "Acertar gana el doble", "Casillas hasta la meta", "Gira el móvil…", "Apostó X a Y y falló", "Le reparte un All-in X", todo `race_texts.dart` salvo lo indicado, "All-in · 10 fichas" y "En la Copa, cada All-in vale 10 fichas".

## Mazos, niveles y Abecedario

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `games/prompt_deck/prompt_deck_screens.dart:112` | Empezar · $count cartas | Jugar (sin número de cartas, 2026-11-26) | No revelar cuántas cartas hay guardadas | |
| `prompt_deck_screens.dart:201-202` | Se pierde el punto por el que ibas en el mazo. Las fichas que ya has marcado se quedan en la Copa. | Pierdes el sitio en el mazo. Las fichas ya marcadas se quedan en la Copa. | Más corto, mismo aviso | |
| `prompt_deck_screens.dart:463` | Ya registrado en la Copa | Ya anotado en la Copa | Mismo verbo que el Infiltrado ("Fichas anotadas") | `prompt_deck_pay_test.dart` |
| `prompt_deck_screens.dart:726` | ¡Se acabaron las cartas! | Fin de la partida (botón "Otra partida") | Sin exclamación; voz de mesa | |
| `prompt_deck/level_chips.dart:89` | Puedes combinar varios niveles. | Se pueden mezclar niveles. | Más corto | |
| `games/abecedario/ui/abecedario_play_screen.dart:543` | ¡Abecedario completo! | Llegasteis a la Z | Resultado con carácter, sin exclamación | |
| `abecedario_play_screen.dart:563` | Otra vez | Otra vuelta | Igual que Trivia y Geografía | |
| `abecedario_play_screen.dart` (botones) | (nuevo) | Tooltips `Acierto` y `Fallo` (solo icono, sin texto visible) | Registro solo para repasar, sin fichas (D21) | `abecedario_test.dart` |
| `abecedario_play_screen.dart` (fin) | (nuevo) | Recuadros `Aciertos` / `Fallos` / `Sin marcar`; secciones `Para repasar` y `Todas las letras`; `Sin fallos: nada que repasar.`; sin marcas: `No anotasteis aciertos ni fallos. En la próxima vuelta marcadlos al desvelar cada respuesta y aquí tendréis qué repasar.` | Resumen para aprender (D21) | `abecedario_test.dart` |

Se mantienen: diálogo +18 del nivel Atrevido (`level_chips.dart:24-36`, significado legal), "Suave / Picante / Atrevido", "NIVEL", "Elige al menos un nivel", "¿Quién paga? · 1 ficha", las cuatro pistas "Marca a…", "−1 en la Copa: …", "Toca o desliza para la siguiente", "Barajar otra vez", "— o —", "Jugar · 27 letras", "Desvelar ya", "Siguiente", "Terminar" y los textos de ajustes de Abecedario.

## Copa y Créditos

> **D26 (2026-12-01): la Copa de la noche está oculta** (`kCupEnabled = false`). Sin Copa, la app no muestra: el icono del trofeo en la home, "Ver Copa", "Fichas anotadas / Ya cuenta en la Copa de la noche.", "−N en la Copa" (pasa a "−N fichas"), "En la Copa, cada All-in vale 10 fichas" (pasa a "Cada All-in vale 10 fichas"), el subtítulo de "Acertar gana el doble" (pasa a "Acertar vale el doble de lo apostado") ni la ayuda de la Copa. Las tablas de esta sección y las de arriba que citan la Copa siguen vigentes para cuando se reactive.

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `app/cup_screen.dart:42` | Cada ronda suma las fichas ganadas y resta las perdidas: va ganando quien más ha ganado o menos ha perdido. | Cada ronda suma las fichas ganadas y resta las perdidas. Manda quien más ha ganado o menos ha perdido. | Mismo cálculo, más seco | `cup_screen_test.dart` (`textContaining('va ganando quien más ha ganado')`) |
| `cup_screen.dart:66` y `:396` | Va ganando | Va en cabeza | Lenguaje de carrera; neutro en género | `cup_screen_test.dart` ("Va ganando: Luis") |
| `cup_screen.dart:70` y `:343` | El que más ha perdido | El que más ha pagado | "Pagar" es el verbo de la casa | `cup_screen_test.dart` |
| `cup_screen.dart:95` y `:100` | Jugador eliminado | Jugador retirado | Como un caballo retirado de la carrera | |
| `cup_screen.dart:147` | Es de hace más de 12 horas. Puedes empezar una noche nueva desde la Copa. | Lleva más de 12 horas abierta. Puedes empezar otra noche desde la Copa. | Más claro | |
| `cup_screen.dart:203` | Se borrará la clasificación y las estadísticas de esta noche. No se puede deshacer. | Se borran la clasificación y las estadísticas de esta noche. No hay vuelta atrás. | Mismo aviso, menos burocrático | |
| `cup_screen.dart:223` y `:371` | Compartir resultado | Compartir la Copa | Dice qué se comparte | |
| `cup_screen.dart:256` | Todavía no hay puntuaciones | Aún no ha corrido nadie | Vacío con gracia | `cup_screen_test.dart` |
| `cup_screen.dart:260` | Juega unas rondas y aquí aparecerá la clasificación de la noche. | Jugad unas rondas y aquí saldrá quién manda esta noche. | Plural de grupo, más corto | |
| `cup_screen.dart` (2026-11-26) | Aún no ha corrido nadie | Aún no hay rondas que cuenten | "Corrido" solo vale para la Carrera; la lista de juegos sale del registro | `cup_screen_test.dart` || `cup_screen.dart` (2026-11-26) | Va en cabeza / Empate a -2 fichas con líder a cero o en negativo | Nadie va en positivo (cerrada la noche: Nadie ha acabado en positivo) · Los que menos han perdido: … | La Copa constata y no celebra pérdidas (D17); "Líder: …" de "Por juego" pasa a "Nadie en positivo" | `cup_screen_test.dart` |
| `cup_screen.dart` (2026-11-26) | Va en cabeza / Empate a -2 fichas, con el líder a cero o en negativo | Nadie va en positivo (cerrada la noche: Nadie ha acabado en positivo) · Los que menos han perdido: … | La Copa constata y no celebra pérdidas (D17); el "Líder: …" de "Por juego" pasa a "Nadie en positivo" | `cup_screen_test.dart` |

Se mantienen: "Copa de la noche", "Ver Copa", "Clasificación", "Por juego", "Líder", "Ganador", "Nueva noche", "¿Empezar una noche nueva?", "Cancelar", el texto que se comparte (salvo "Va ganando" y "El que más ha perdido", que deben coincidir con la pantalla) y **toda la pantalla de Créditos** (`app/credits_screen.dart`): atribuciones, licencias y "Juega con responsabilidad" no se tocan.

## Ajustes y bienvenida

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `app/settings_screen.dart:92` | Qué pasa cuando alguien pierde fichas | Cómo se pagan las fichas perdidas | Coincide con la ayuda de la Carrera ("El modo de Ajustes decide cómo se pagan") | |

Se mantienen a propósito:
- Bienvenida (`app/welcome_screen.dart`): "+18", "Juega con responsabilidad", "Nadie está obligado a beber", "Política de privacidad" y "Entendido". Es un aviso legal; "Entendido" es el acuse de recibo y no debe sonar a broma.
- Diálogo de Sorbos (`settings_screen.dart:34-43`): sin cambios. Es el aviso +18 y la frase "obligado a beber" ya está permitida por el test.
- "Puntos / Retos / Sorbos", "Consecuencias", "Sonido", "Música y efectos", "Vibración", "Soporte", "Créditos", "Versión", "No se pudo abrir el enlace".

## Jugadores y vacíos

| Archivo:línea | Texto actual | Texto nuevo | Motivo | Test |
|---|---|---|---|---|
| `core/players/players_screen.dart:62` | Jugadores | La cuadra | Coherente con "Forma la cuadra" del menú | |
| `players_screen.dart:72` | Añade a la gente con la que juegas.\nSe guardan para las próximas partidas. | Apunta a quien juega esta noche.\nLa cuadra se guarda para la próxima. | Vacío con gracia, mismo dato (se guardan) | |
| `players_screen.dart:38` | El nombre no puede estar vacío | Escribe un nombre | Igual que el campo de alta (`player_widgets.dart:62`) | |
| `players_screen.dart:40` y `core/players/player_widgets.dart:67` | Ya hay un jugador con ese nombre | Ese nombre ya está en la cuadra | Voz de la casa, misma longitud | `players_ui_test.dart` |
| `players_screen.dart:53` | ${p.name} eliminado | ${p.name} se retira | Neutro en género ("eliminado" era masculino) | |

Se mantienen: "Escribe un nombre", "Nombre del jugador", "Añadir", "Renombrar", "Guardar", "Cancelar", "Deshacer", "Eliminar", "1 jugador / N jugadores".

Resto de vacíos y errores ya cubiertos en sus zonas: Copa (`cup_screen.dart:256-260`), estadísticas de Carrera, resultado de Carrera, Infiltrado sin partida, Trivia y Geografía sin partida. Los errores de carga ("No se pudo cargar el contenido…") se quedan como están: en un error, claridad antes que gracia.

## Ayuda (`assets/content/es/ayuda.json`)

Solo cambia la entrada `carrera` (mismo esquema y mismos ids):
- Paso 4: "Si aciertas, repartes tus fichas; si fallas, las pierdes." pasa a "Si aciertas, cobras fichas; si fallas, pagas lo apostado." Lo anterior no coincidía con la pantalla de resultado ("Ana gana 3 fichas"); el reparto solo existe con All-in (paso 5).
- Consejo: citaba «Acertar reparte el doble», pero el interruptor se llama «Acertar gana el doble» (`race_setup_screen.dart:147`). Corregido.

## Glosario de la casa

| Término | Uso | No usar |
|---|---|---|
| **Tragos** | Modo por defecto, solo con +18 confirmado. Unidad: "1 trago", "3 tragos". Un trago es un sorbo, no un vaso (D35) | sorbos, chupito, copa, vaso, castigo, fichas |
| **Puntos** | Modo sin alcohol y unidad de la Copa. "1 punto", "3 puntos". Masculino: "cuántos", "los resta" (D35) | fichas, créditos, monedas |
| **o agua** | Alternativa a cualquier trago, con el mismo peso visual. Formato único: "3 tragos o agua" | "o reto", "· o agua" en gris o en letra pequeña |
| **All-in** | Apuesta máxima. Vale **10** (puntos o tragos). Plural invariable: "2 All-in". En Tragos, la cifra va en el resultado, siempre con "o agua" | "×2", all in, allin |
| **Le toca / les toca** | Quien pierde en Tragos, siempre con "o agua": "A Luis le tocan 2 tragos o agua"; cabecera "Les toca". En las cartas, neutro: "Al más señalado le toca lo que diga la carta" | "paga", "castigo", "bebe" sin "o agua" |
| **Bebe** | Solo en Tragos, una línea por pantalla como mucho y con "o agua": "Bebe 2 tragos o agua" | "¡Bebe!", "a beber", "bebe más" |
| **Reparte / reparten** | Quien acierta en Tragos: "Ana reparte 3 tragos"; sello "REPARTE". También All-in ("Reparte 2 All-in") y roles del Infiltrado | "cobra", "gana tragos" |
| **Suma / resta** | Ganar y perder en Puntos: "Ana suma 3 puntos", "Restan: Luis (−3)"; sellos "SUMA" / "RESTA" | "cobra", "paga" |
| **A nadie le toca / Nadie resta** | Ronda sin perdedores en Tragos / Puntos | "Nadie paga" |
| **Cuentan** | Lo que suma a la Copa. Texto vigente: `docs/research/textos_copa_c.md`. Solo dentro de la Copa: "Cuentan: Carrera de caballos y El Infiltrado" | "suman" o "Suman a la Copa" en la home; "Sin marcador" |
| **Anotar** | Registrar en la Copa. En Puntos: "Puntos anotados en la Copa de la noche."; en Tragos: "Ya cuenta en la Copa de la noche." | registrar, guardar |
| **Copa de la noche** | Clasificación de toda la sesión. Siempre con mayúscula en "Copa" | ranking, marcador |
| **Nueva noche** | Reiniciar la Copa | reset, reiniciar |
| **Cuadra** | El grupo de jugadores guardado. "Forma la cuadra", "La cuadra" | equipo, plantilla |
| **Boleto** | La apuesta de un jugador en la Carrera (palo + puntos o tragos) | ticket |
| **Habinson** | La app y su arranque. "Se abre la noche" | |
| **Haced vuestras apuestas** | Invitación a apostar antes de la carrera | "¡Apostad ya!" |
| **En el podio / Pleno / Gran carrera** | Escala de resultado en los juegos de preguntas: perfecto = Pleno; 80 % = Gran carrera; 50 % = En el podio; menos = Hoy no era tu carrera | "¡Genial!", "¡Perfecto!" |
| **Retirado / se retira** | Jugador borrado | eliminado (además es masculino) |
| **Otra vuelta** | Repetir en Trivia, Geografía y Abecedario. Carrera usa "Revancha"; Infiltrado, "Otra ronda" | Otra vez, Otra partida |
| **Jugar** | Botón de inicio, sin recuento (no se revela el tamaño del mazo). Antes "Jugar · N preguntas" | Empezar, Jugar · N preguntas |
| **Pregunta N / Carta N** | Cabecera de progreso, sin total. Nunca "n / total" (salvo "Jugador 1 de 4" y "Voto 1 de 4", que cuentan jugadores) | 1/10, 1 de 10, barra de progreso |
| **Suave / Picante / Atrevido** | Niveles de los mazos y del Infiltrado | |
| **Tragos / Puntos** | Los dos modos de "Qué hay en juego" (D35; Retos ya no existe). Tragos es el único sitio donde se habla de beber, siempre con "o agua" y solo +18 | Fichas, Retos, Sorbos como etiqueta |
| **Tengo 18 o más / Seguir sin +18** | Botones del único diálogo +18 ("Solo para mayores de 18"), para el modo y para Atrevido. Sin "Cancelar": el secundario dice qué pasa | Cancelar, Aceptar |
| **Ni idea** | Rendirse en una pregunta | No lo sé |
| **Seguir / Salir** | Botones del diálogo "¿Salir de la partida?" en todos los juegos | |

Reglas de estilo para cualquier texto nuevo:
- Tuteo al jugador que tiene el móvil; vosotros cuando se habla al grupo ("Jugad", "Debatid").
- Nada de emoji dentro de cadenas de interfaz. Excepción: el texto que se comparte fuera de la app.
- Sin punto final en botones, chips ni títulos. Con punto en frases completas de ayuda o aviso.
- Avisos +18, privacidad, créditos y ayuda: se puede pulir el tono, nunca quitar información.

## Cambios 2026-11-26 (sin totales y apuesta por carta)

| Dónde | Antes | Ahora | Motivo |
|---|---|---|---|
| Cartas (cabecera) | `1 / 15` y barra de progreso | `Carta 1` | No revelar cuántas cartas hay guardadas |
| Trivia y Geografía (cabecera) | `1 / 10` y barra | `Pregunta 1` | Igual |
| Setup de Trivia y Geografía | `Jugar · N preguntas` | `Jugar` | Con "Todas" el número era el tamaño del banco |
| Setup de Geografía | `Tu récord: 8/10` | `Tu récord: 8` | Igual |
| Setup del Infiltrado | `N palabras en el mazo` | (solo sale el aviso "No quedan palabras con estos niveles.") | Igual |
| ¿Quién es más probable? (carta) | `¿Quién paga?` y chips | En Fichas, nada; en Retos `¡Por un reto!` (D20: nunca un número; el nivel del reto sale de la intensidad 1-3); en Sorbos `Por 2 sorbos · o agua o reto` (1 a 3) | La Copa deja de restar por ser señalado |
| ¿Quién es más probable? (Retos/Sorbos) | banner por jugador marcado | banner "El más señalado" con tope de 3; en Sorbos, "o agua o reto" visible | Se mantiene el tope y la alternativa |
| Final de partida de cartas | `Se acabó el mazo` / `Barajar de nuevo` | `Fin de la partida` / `Otra partida` | Partida de duración fija |

## Vocabulario por modo (2026-11-26, D19)

Dos capas: la consecuencia va en la unidad del modo (`reto(s)` o `sorbo(s) · o agua o reto`); la Copa sigue en fichas. Fuera de la Copa, "ficha" solo en modo Fichas. Textos origen: `docs/research/textos_vocabulario.md`.

| Dónde | Fichas | Retos | Sorbos |
|---|---|---|---|
| Botón tras la carrera | ¿Quién paga? | ¿A quién le toca? | ¿A quién le toca? |
| Cabecera de quien acierta / sello | Cobran / COBRA | Aciertan / ACIERTA | Aciertan / ACIERTA |
| Título del boleto ganador | Ana cobra 3 fichas | Ana acierta | Ana acierta |
| Motivo | Apostó 3 fichas a Oros | Apostó a Oros | Apostó a Oros |
| Cabecera de quien falla / sello | Pagan / PAGA | Les toca / LE TOCA | Les toca / LE TOCA |
| Nadie acierta | Nadie acertó. Pagan todos. | Nadie acertó. Les toca a todos. | Nadie acertó. Les toca a todos · o agua o reto. |
| Reparto del All-in | Reparte 2 All-in a 2 personas distintas | Reparte 2 All-in · un reto a cada uno | Reparte 2 All-in · 10 sorbos cada uno · o agua o reto |
| Línea por boleto `−N en la Copa` y `cada All-in vale 10 fichas` | (nada / sí) | quitadas | quitadas |
| Nota sobre `Ver Copa` (Carrera e Infiltrado) | Fichas anotadas en la Copa de la noche. | Ya cuenta en la Copa de la noche. | Ya cuenta en la Copa de la noche. |
| Selector de apuesta: rótulo, tooltips, etiqueta | fichas · Bajar apuesta / Subir apuesta · 2 fichas | apuesta · Bajar apuesta / Subir apuesta · Apuesta de 2 | sorbos (vasos) · Bajar apuesta / Subir apuesta · 2 sorbos |
| Nota bajo `Boletos` | (nada) | Un reto: más fuerte cuanto más apuestas | Cada vaso, un sorbo · o agua o reto |
| Botón All-in | All-in  ·  10 fichas | All-in  ·  reto máximo | All-in  ·  10 sorbos |
| Infiltrado (reglas) | si lo pilláis, paga 2 fichas; si se escapa, los demás pagan 1 cada uno. | si lo pilláis, le toca un reto picante; si se escapa, un reto suave a cada uno de los demás. | si lo pilláis, le tocan 2 sorbos; si se escapa, 1 a cada uno de los demás. Siempre o agua o reto. |

Iguales en los tres modos: `Acertar gana el doble` (con subtítulo "Quien acierta suma el doble en la Copa"), `Elige palo, apuesta y que corra tu caballo` (home), estadísticas `en contra` / `a favor`, etiqueta accesible de la ficha dibujada (`Apuesta de N` en Fichas; en Sorbos el vaso dice `N sorbos`, D28).

Copa (en fichas en los tres modos): líder con 0 → `Sin perder nada: Ana y Luis`; en negativo, una persona → `Quien menos ha perdido: Ana`; empate → `Quienes menos han perdido: Ana, Luis y Eva`. Sustituye a "Los que menos han perdido".

Ayuda (`ayuda.json`, sin "sorbo" ni "ficha" en Carrera e Infiltrado): "Haz tu apuesta o ve a por todas con el All-in."; "Si aciertas, sumas en la Copa; si fallas, te toca lo que apostaste. El modo elegido decide qué se juega."; Copa: "La Copa cuenta en fichas, sea cual sea el modo…". Carta `qp043`: "Perder tres fichas" pasa a "Confesar a quién de aquí besarías".

Desde D28, en Sorbos la apuesta (1 a 9) se dibuja con vasos y 1 vaso = 1 sorbo; el All-in vale 10 sorbos. Sin tope por ronda.

## Cambio de nombre (2026-11-26, D16)
- La app se llama **Habinson**. El lema de la home pasa de "Se abre el paddock" a **"Se abre la noche"** (`lib/app/home_screen.dart`), porque "paddock" ya no es el nombre de la casa.

## Retos: un solo reto por evento (D20, 2026-11-26)
En Retos nunca se escribe "N retos". Cada evento con consecuencia muestra UN reto de `retos.json` cuyo nivel depende de la intensidad (1 suave, 2 picante, 3 o más atrevido con +18; sin +18, picante).

| Dónde | Texto en Retos |
|---|---|
| Cantidad en el banner | `Un reto` |
| Titular de carta de apuesta (¿Quién es más probable?) | `¡Por un reto!` |
| Yo nunca ("Quien lo haya hecho") | `Un reto` + el reto de nivel según la intensidad aleatoria 1 a 3 de la carta (sin titular en la carta) |
| Selector de modo (home y Ajustes) | `Lo que pierdes se cumple con un reto. Más fuerte cuanto más pierdes.` |
| Carrera | No se ofrece en Retos (D21): ya no hay nota bajo `Boletos` ni All-in de reto |
| Copa (sin Carrera) | `Cuentan: El Infiltrado` · `Aquí cuentan los votos. Manda quien acaba con más fichas.` · vacío: `Para que aquí salga quién manda, jugad a El Infiltrado y ¿De quién es?` (la lista sale del registro; sin punto si acaba en "?") |
| Infiltrado (reglas) | `si lo pilláis, le toca un reto picante; si se escapa, un reto suave a cada uno de los demás.` |

## Tragos y Puntos (D35, 2026-12-11)

Sustituye a "Vocabulario por modo (D19)" y a "Retos: un solo reto por evento (D20)", que quedan como historial. Detalle y equivalencias archivo por archivo: `docs/research/textos_tragos.md`.

Criterio: en Tragos se informa sin empujar. "Le toca" antes que "bebe"; el agua siempre en la misma línea y con el mismo peso; nunca se cuenta, celebra ni compara lo que bebe cada uno. En Puntos no aparece "trago", "beber" ni "agua".

| Dónde | Tragos | Puntos |
|---|---|---|
| Selector de modo (etiqueta y descripción) | `Tragos` · `Solo +18. Un trago es un sorbo y siempre vale agua.` | `Puntos` · `Sin alcohol. Se suma y se resta por honor.` |
| Cantidad en el banner | `2 tragos o agua` | `−2 puntos` / `−1 punto` (con Copa: `−2 en la Copa`) |
| Carrera, ganador | `Reparten` · `REPARTE` · `Ana reparte 3 tragos` | `Suman` · `SUMA` · `Ana suma 3 puntos` |
| Carrera, perdedor | `Les toca` · `LE TOCA` · `Les toca: Luis (3 tragos o agua)` | `Restan` · `RESTA` · `Restan: Luis (−3)` |
| Carrera, nadie acierta | `Nadie acertó. A cada uno le toca lo suyo, o agua.` | `Nadie acertó. Todos restan lo apostado.` |
| Carrera, botón tras la carrera | `¿A quién le toca?` | `Ver resultado` |
| Carrera, nota bajo `Boletos` | `Un trago es un sorbo. Siempre vale agua.` + `Juega a tu ritmo. Nadie lleva la cuenta de nadie.` | (nada) |
| Regla del doble (título · subtítulo) | `Quien acierta reparte el doble` · `Reparte el doble de tragos de los que apostó.` | `Quien acierta suma el doble` · `Suma el doble de lo que apostó.` |
| Infiltrado (reglas) | `si lo pilláis, le tocan 2 tragos; si se escapa, 1 a cada uno de los demás. Siempre vale agua.` | `si lo pilláis, resta 2 puntos; si se escapa, los demás restan 1 cada uno.` |
| Mazos, apuesta de la carta | `Por 2 tragos o agua` + `Juega a tu ritmo. Nadie lleva la cuenta de nadie.` | (nada) |
| Cifras, nadie pierde | `A nadie le toca esta ronda.` | `Nadie resta esta ronda.` |

Moderación (solo en Tragos; en Puntos o sin +18, `Nadie está obligado a nada.`):

| Dónde | Texto |
|---|---|
| Bienvenida | `Nadie está obligado a beber. Siempre vale agua.` · `Si bebes, no conduzcas.` |
| Al activar Tragos | `Un trago es un sorbo y siempre vale agua. Si bebes, no conduzcas.` |
| Aviso de pausa (no bloquea; 10 o más tragos a una persona en una ronda) | `Esta ronda ha ido fuerte. ¿Una pausa con agua?` · botón `Seguir` |
| Ayuda (pintado desde Dart, no en `ayuda.json`) | `Tragos con cabeza` · `Un trago es un sorbo, no un vaso. Cada uno bebe a su ritmo o pide agua, sin explicaciones. Si bebes, no conduzcas.` |
| Créditos | `Solo para mayores de edad. Nadie está obligado a beber: cualquier trago se cambia por agua. Si bebes, no conduzcas.` |
| Diálogo +18 | `Solo para mayores de 18` · `Esta parte incluye contenido adulto y tragos (alcohol). Actívala solo si todos los presentes tienen 18 años o más.` · `Sin confirmar, se juega a Puntos y sin el nivel Atrevido.` · `Tengo 18 o más` / `Seguir sin +18` |

Nunca, en ningún modo: "chupito", "copa" (como bebida), "vaso entero", "de golpe", "fondo", "hasta el final", "aguantar", "el que más bebe", "borrachera", marcas de bebida.

Tiendas y web (`docs/store/ficha_es.md`, `ficha_es_ios.md`, `docs/soporte.html`): Habinson es un "recopilatorio de juegos de fiesta"; Tragos se presenta como opcional y solo +18, con la definición del trago, el agua y "Si bebes, no conduzcas". Nada de tragos en títulos, subtítulos, palabras clave ni capturas.

## Mesa: cada uno con su móvil (B5.1, 2026-12-09, D29 y D31)

> D35: hasta la fase 4 (`cs:2`, +18 en cada móvil) la Mesa se juega a **Puntos**. Donde abajo pone "Fichas o Retos", léase "Puntos" (`mesa_texts.dart`: `En la Mesa se juega a Puntos.`).

Todos los textos están en `lib/core/mesa/mesa_texts.dart` (Dart puro). Las pantallas de B6 y B7 no llevan cadenas sueltas.

Criterio:
- **"la Mesa"** (con mayúscula) es el modo; **"la mesa"** es una partida concreta con su código.
- Sin género: "quien abre la mesa" en lugar de "el anfitrión"; "Sin conexión" en lugar de "desconectado"; etiqueta del asiento "Abre la mesa".
- Solo Fichas y Retos (D31). El tercer modo no se nombra en la Mesa: si estaba activo, la mesa abre en Fichas con un aviso.
- "Suma" y "paga" solo en Fichas; en Retos, "le toca" (D19).
- La privacidad dice lo mismo que el plan y la política: solo viajan el nombre y la partida, cifrados, entre los móviles de la mesa.

| Dónde | Texto |
|---|---|
| Home (entrada) | `Cada uno con su móvil` · `Una mesa, varios móviles, sin internet` |
| Pantalla previa | `Cómo funciona la Mesa`: `Alguien abre la mesa y los demás se unen con su código. Cada uno juega desde su móvil.` · `No usa internet. Los móviles se hablan por la misma Wi-Fi o por el punto de acceso de quien abre la mesa.` · `Solo viajan tu nombre y la partida, cifrados, entre los móviles de la mesa. Nadie más los recibe y no se guardan al cerrarla.` · `En la Mesa se juega a Fichas o Retos.` |
| Botones de entrada | `Abrir mesa` · `Unirme con código` |
| Nombre | `Tu nombre` · `Así te verán en la mesa.` · `Escribe un nombre` · `Como mucho 16 caracteres` |
| Abrir mesa | `Abriendo la mesa…` · `Código de la mesa` · `Que cada uno lo escriba en su móvil, en «Unirme con código».` · `Todos en la misma Wi-Fi o en el punto de acceso de este móvil.` · `No salgas de la app en este móvil: si sales, los demás se quedan esperando.` · `IP de esta mesa: …` |
| Punto de acceso y Wi-Fi con aislamiento | `Sin Wi-Fi también se juega: activa el punto de acceso de este móvil y que los demás se conecten a él. No hacen falta datos.` · `Algunas Wi-Fi de bares y hoteles no dejan que los móviles se vean. Si nadie consigue entrar, usa el punto de acceso de este móvil.` |
| Modo (al abrir con un modo que no está en la Mesa) | `En la Mesa se juega a Fichas o Retos. Esta mesa empieza en Fichas.` |
| Unirse | `Unirme con código` · `Código de la mesa` (pista `KTR-37`) · `Te lo da quien ha abierto la mesa.` · `El código son 3 letras y un número, como KTR-37.` · `Entrar` · `Buscando la mesa…` · avanzado: `Escribir la IP` · `IP de la mesa` · `Solo si el código no funciona. Sale en el móvil de quien abre la mesa.` · `Esa IP no es válida` |
| Lector de pantalla | `KTR-37` se lee "K, T, R, 37" |
| Sala de espera | `La mesa` · `Esperando a que se sienten los demás…` · `4 en la mesa` · `Caben 10 como mucho.` · `Hacen falta al menos 3 en la mesa.` · `Tú` · `Abre la mesa` · `Sin conexión` · `Reconectando…` · `Te has sentado como Ana.` · `Ana se ha sentado` · `Ana ha perdido la conexión` · `Ana ha vuelto` · invitado: `Cuando estéis todos, Luis elige juego y empieza.` |
| Juego y modo | `Se juega a` · `Fichas` / `Retos` · `Elige juego` · `No hay ningún juego que tengáis todos. Actualizad la app.` · `Empezar` |
| Quitar de la mesa | `Quitar de la mesa` · `¿Quitar a Ana de la mesa?` · `Su móvil sale de la mesa y deja de ver la partida.` · `Quitar` · `Ana ya no está en la mesa` · a quien quitan: `Te han quitado de la mesa` · `Quien la abrió te ha sacado de la partida.` |
| Durante la partida | `Esperando a Ana…` / `Esperando a Ana y Luis…` · `Hecho. Esperando a los demás…` · `Seguir sin Ana` (inactivo: `Seguir sin Ana (12)`) · Fichas: `Esta ronda, Ana no suma ni paga.` · Retos: `Esta ronda, a Ana no le toca nada.` · votación: `Esta votación sigue sin el voto de Ana.` |
| Quien abre sale de la app | `Esperando a Luis, que abrió la mesa…` · `Si vuelve a la app, la partida sigue donde estaba.` |
| Salir y cerrar | invitado: `Salir de la mesa` · `¿Salir de la mesa?` · `Puedes volver con el mismo código mientras siga abierta.` · `Salir` / `Seguir`; quien abre: `Cerrar mesa` · `¿Cerrar la mesa?` · `Se acaba la partida para todos.` |
| Mesa cerrada | `La mesa se ha cerrado` · `La partida se queda aquí. Para seguir, abrid otra mesa.` |
| No se encuentra (IP o red) | `No se encuentra la mesa` · `Revisa el número del código y que estéis en la misma Wi-Fi o en el punto de acceso de quien la abre.` |
| `rechazo: codigo` | `Código equivocado` · `La mesa existe, pero las letras no coinciden. Revísalas y vuelve a probar.` |
| `rechazo: espera` | `Demasiados intentos` · `Espera 30 segundos y vuelve a probar.` |
| `rechazo: llena` | `La mesa está llena` · `Caben 10 como mucho. Si alguien se levanta, hay sitio.` |
| `rechazo: en_partida` | `La partida ya ha empezado` · `Podrás sentarte cuando acabe esta.` |
| `rechazo: version` | `Actualiza la app` · `Este móvil y el de la mesa tienen versiones distintas. Actualizad la app en los dos.` |
| Sin Wi-Fi | `Este móvil no está en ninguna Wi-Fi` · invitado: `Conéctate a la Wi-Fi de la mesa o al punto de acceso de quien la abre.` · quien abre: `Para abrir una mesa, conecta este móvil a una Wi-Fi o activa su punto de acceso.` |
| Otros errores | `No se pudo abrir la mesa` · `Vuelve a probar en unos segundos.` · `Se ha perdido la conexión. Reconectando…` · `Reintentar` · `Volver` |
| Permiso de red local (iOS, B10) | `Falta el permiso de red local` · `Sin él, los móviles de la mesa no se ven. Actívalo en Ajustes, Habinson, Red local.` · texto de uso: `Para jugar con los móviles de tu mesa en la misma Wi-Fi. No se usa internet.` |

Glosario de la Mesa:

| Término | Uso | No usar |
|---|---|---|
| **Mesa / la Mesa** | La partida con varios móviles; con mayúscula, el modo | sala, lobby, room |
| **Abrir mesa / Cerrar mesa** | Crear y terminar una mesa | crear sala, hostear |
| **Unirme con código** | Entrar en una mesa | conectarse, join |
| **Código de la mesa** | `KTR-37`: 3 letras y un número | PIN, contraseña, clave |
| **Quien abre la mesa** | El móvil que la abrió; en el asiento, `Abre la mesa` | anfitrión, host, admin (en pantalla) |
| **Sentarse** | Avisos de la sala: `Ana se ha sentado`. El botón sigue siendo `Unirme con código` | conectarse, entrar al lobby |
| **Quitar de la mesa** | Echar a alguien | expulsar, banear, kick |
| **Seguir sin Ana** | Continuar sin quien no responde | saltar, ignorar |
| **Sin conexión** | Asiento caído | desconectado, offline |
