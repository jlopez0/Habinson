# OBSOLETO · Cuestionarios de clasificación por edad · Habinson v1.0

> **OBSOLETO desde el 11/12/2026 (D35). No usar para rellenar ningún formulario.** Describe el modelo anterior (fichas, Retos y Sorbos opcional), que ya no existe. Las respuestas vigentes están en `docs/store/CUESTIONARIOS_EDAD.md` y el orden de publicación en `docs/store/CHECKLIST_PUBLICACION.md`. Se conserva solo como histórico.

Objetivo: **Apple 18+** y **PEGI 16–18** en Google Play (IARC).
Base: `docs/CONTENIDO.md` (sección "Ficha de tienda y clasificación por edades"), `docs/decisions.md` (D2, D4, D5, D11), `docs/privacidad.html` y el código de `lib/`.

> Aviso: el texto exacto de las preguntas y cómo se traduce cada respuesta en una edad lo deciden IARC y Apple, y cambian. Antes de enviar, compara cada pregunta con el formulario real. Lo marcado con ❓ hay que confirmarlo en pantalla. No es asesoría legal.

## Hechos que se declaran

| Hecho | Dónde está | Declaración |
|---|---|---|
| Referencias sexuales **sugeridas**, nunca explícitas | Nivel Atrevido de Yo nunca, ¿Qué preferirías?, ¿Quién es más probable?, Retos y El Infiltrado ("Subido de tono") | Sí, leves y poco frecuentes. Desactivado por defecto y tras confirmar +18 |
| Temas pícaros (ligues, ex, cuernos, celos) | Nivel Picante (activo por defecto en los mazos de cartas, junto a Suave) | Temas maduros o sugerentes, leves |
| Mención de alcohol (sorbos) | Solo el modo opcional **Sorbos**: diálogo +18, banner de consecuencias y bienvenida ("Nadie está obligado a beber") | Referencias a alcohol, poco frecuentes. Nunca se anima a beber: sin tope por ronda desde D28 (revisar), alternativa "agua o reto" visible, sin nombres de bebidas en el contenido |
| Apuestas con fichas sin valor | Carrera de caballos (1–5 fichas, All-in = 10) | Juego de azar **simulado**, sin dinero real ni compras |
| Lenguaje | Lista negra de insultos en todo el contenido (`test/content_test.dart`) | Sin palabrotas |
| Violencia, terror, drogas, tabaco | No hay | No |
| Contenido de usuarios, chat, web abierta | No hay. Solo se escriben nombres de jugadores, que no salen del móvil | No |
| Compras, anuncios, datos | No hay compras, anuncios ni recogida de datos | No |

---

> **Actualización B9 (10/12/2026, Mesa, D31/D32).** Todo lo anterior es la v1.x sin Mesa. En la build de Android con `--dart-define=MESA=true` cambian estas filas (detalle y fuentes en `docs/research/cumplimiento_mesa_b0.md`; respuestas pregunta por pregunta en `docs/store/CUESTIONARIOS_EDAD.md`):
> - **Interacción entre usuarios**: de "No" a **"Sí"** (D31 preveía "No"; B0.2 lo corrige). Matiz: solo con los móviles de la misma mesa, por red local, sin chat ni texto libre, y solo el nombre es visible. No cambia la edad (PEGI 18). Comparte ubicación: No. Compras: No.
> - **Contenido generado por usuarios**: IARC según el texto real del formulario; Apple (B10) "No" (no es distribución amplia). Mitigación: el anfitrión filtra los nombres y puede quitar a un asiento.
> - **Seguridad de los datos (Play)**: sigue **"No se recogen ni se comparten datos"**, ahora por la excepción de cifrado de extremo a extremo (el nombre y la partida solo viajan cifrados, entre los móviles de la mesa; el desarrollador no recibe nada). Ya no vale "no hay cifrado en tránsito porque no hay envío". Plan B si Google lo cuestiona: declarar "Nombre" como efímero, opcional y no compartido.
> - **Hechos**: la fila "Contenido de usuarios, chat, web abierta" pasa a "Solo el nombre del jugador, visible para los móviles de su mesa; sin chat". Permiso nuevo: `INTERNET`.
> - **Ficha**: "sin conexión" pasa a "sin internet" (ver `docs/store/ficha_es.md`, sección de la Mesa).

## Google Play · Cuestionario IARC

**Categoría:** Juego.

| Bloque | Respuesta sugerida | Justificación |
|---|---|---|
| Violencia | No | Ningún juego la muestra |
| Miedo / terror | No | — |
| Sexualidad | **Sí: referencias o insinuaciones sexuales (sin desnudos ni actos explícitos)** | Nivel Atrevido. Lo exige `docs/CONTENIDO.md`; no declararlo puede suponer la retirada |
| Lenguaje | No a palabrotas. ❓ Humor sugerente/grosero: **Sí** si el formulario lo pregunta aparte | Picante y Atrevido son pícaros, sin insultos |
| Sustancias controladas | **Sí: alcohol (referencia y uso representado).** No: drogas, tabaco | Modo Sorbos opcional: el banner dice "N sorbos · o agua o reto". Es texto, sin imágenes ni nombres de bebidas. Aunque esté desactivado de serie, la app contiene la mecánica; marcar "No" sería una declaración incorrecta y Google puede retirar la app |
| ¿Fomenta o instruye a consumir alcohol? | **Sí, si el formulario lo pregunta así** (recomendado). Matiz: opcional, +18, sin tope por ronda desde D28 (revisar), "agua o reto" siempre visible | El modo indica cuántos sorbos tomar: es una mecánica de beber, no una simple mención. Responder Sí sube la edad (PEGI 18), que ya es el objetivo (público 18+); responder No arriesga una declaración incorrecta |
| Juegos de azar | **Sí: azar simulado.** No: dinero real, premios ni compras | Carrera: se apuestan fichas sin valor |
| Interacción entre usuarios, chat | No | Todo en un móvil, sin red |
| Comparte ubicación | No | — |
| Compras digitales | No | — |
| Contenido generado por usuarios | No | Los nombres de jugadores son locales y no se publican |
| Navegador web sin restricciones | No | Solo abre enlaces fijos (privacidad, soporte y licencia CC BY-SA de Créditos) en el navegador del sistema |

**Resultado esperado:** PEGI 18 probable (alcohol con instrucción de beber + azar simulado + insinuaciones sexuales); PEGI 16 como mínimo. Ambos encajan con el objetivo. ❓ Si sale menos de 16, revisar las respuestas de sexualidad y alcohol: no hay que inflar nada, pero tampoco quedarse corto.

### Otras secciones de Play Console

- **Público objetivo y contenido:** solo "18 años o más". ¿Atrae a menores? No.
- **Seguridad de los datos:** no se recogen ni se comparten datos. Los datos se quedan en el dispositivo. No hay cifrado en tránsito porque no hay envío.
- **Anuncios:** no contiene anuncios.
- **Acceso a la app:** todas las funciones están disponibles sin restricciones (no hay cuenta).
- **Política de privacidad:** `https://jlopez0.github.io/Habinson/privacidad.html` (antes, poner el correo y activar Pages).

---

## App Store · Clasificación por edad (App Store Connect)

Escala de Apple: 4+, 9+, 13+, 16+, 18+. Opciones por tema: Ninguno / Poco frecuente / Frecuente.

| Pregunta | Respuesta sugerida | Justificación |
|---|---|---|
| Violencia de dibujos o fantasía | Ninguno | — |
| Violencia realista | Ninguno | — |
| Violencia realista prolongada | Ninguno | — |
| Sangre / Terror | Ninguno | — |
| Tratamientos médicos | Ninguno | — |
| Palabrotas o humor grosero | Poco frecuente | Humor pícaro de Picante y Atrevido, sin insultos |
| Temas maduros o sugerentes | **Poco frecuente** | Picante (ligues, cuernos) y Atrevido |
| Contenido sexual o desnudez | **Poco frecuente** (no "explícito") | Referencias sexuales sugeridas tras +18. Equivale a "temas sexuales o desnudez leves/poco frecuentes" de `docs/CONTENIDO.md` |
| Contenido sexual explícito y desnudez | Ninguno | El contenido nunca es explícito |
| Alcohol, tabaco o drogas (consumo o referencias) | **Poco frecuente** | Modo Sorbos, opcional y +18 |
| Juego de azar simulado | **Poco frecuente** ❓ (o Frecuente si la Carrera se considera el núcleo) | Apuestas de fichas en la Carrera |
| Concursos | Ninguno | No hay premios |
| Apuestas con dinero real | No | — |
| Acceso web sin restricciones | No | Solo enlaces fijos a privacidad y soporte |
| Contenido generado por usuarios | No | — |
| Mensajes y chat | No | — |
| Publicidad | No | — |
| Controles parentales / verificación de edad en la app | No ❓ | Solo hay una confirmación +18 declarativa, no verificación |

> **Nota tras el rediseño (2026-11-25), azar simulado:** con las fichas, el sello COBRA/PAGA y los sonidos de casino, la estética recuerda más a las apuestas. Al rellenar el cuestionario real, valorar la respuesta de "Juego de azar simulado" (Poco frecuente / Infrequent-Mild, o Frecuente / Frequent según la redacción vigente de Apple). Justificación: las fichas no tienen valor, no hay dinero real, compras ni premios. Recomendación: capturas que no parezcan apuestas, priorizando Infiltrado, Trivia y mazos (la Copa está oculta desde D26), y evitando la Carrera con fichas y sello COBRA/PAGA. No se cambian las demás respuestas.

**Resultado esperado:** 16+ o 18+. ❓ Si las respuestas dan menos de 18+, usar la opción de App Store Connect para subir la clasificación (comprobar que existe en el formulario actual). El objetivo es 18+ porque la app se dirige a mayores de edad (`docs/privacidad.html`) y lo anuncia en la bienvenida.

### Otras secciones de App Store Connect

- **Privacidad de la app:** "No se recopilan datos".
- **Cifrado:** `ITSAppUsesNonExemptEncryption = false` (ya en `Info.plist`).
- **Notas para el revisor:** `docs/store/notas_revisor_apple_en.md`.

---

## Coherencia con la ficha y las capturas

- Capturas sin nivel Atrevido ni modo Sorbos (Fase 6).
- La ficha (`docs/store/ficha_es.md`) no nombra el alcohol como objetivo y menciona que el modo para adultos es opcional y está desactivado de serie, igual que estas respuestas.
- Si se añade contenido o un modo nuevo (p. ej. Patata caliente en v1.1), volver a revisar este archivo antes de publicar.
