# Cuestionarios de edad · Habinson v1.0 (respuestas pregunta por pregunta)

Fecha: 27/11/2026, **reescrito el 11/12/2026 para Tragos (D35)**. Responsable: `habin:cumplimiento`. **No es asesoría legal.** Es una propuesta de respuestas sinceras para que Javier las compare con el formulario real antes de enviar.

Sustituye a las tablas de `docs/store/cuestionarios.md` y a la sección IARC de `docs/store/CHECKLIST_GOOGLE_PLAY.md` en lo que choquen (`cuestionarios.md` está marcado como OBSOLETO).

Leyenda: ✅ confirmado en la fuente oficial · ⚠️ riesgo · ❌ incumple · ❓ no verificable desde aquí (hay que confirmarlo en pantalla).

## Punto de partida (D35, decisión de Javier del 11/12/2026)

| Build | Alcohol | Atrevido | Objetivo |
|---|---|---|---|
| Android (Google Play) | **Sí, Tragos por defecto** tras confirmar el +18. Sin +18: Puntos, sin alcohol. "Acertar gana el doble" sin tope (D28, D35), agua siempre al lado, aviso de pausa no bloqueante a partir de 10 tragos por persona y ronda | Sí: sugerente, no explícito, apagado de serie, mismo diálogo +18 | 18+ / PEGI 18 |
| iOS (build normal, **sin** `SORBOS=false`) | **Sí, igual que en Android** | Sí, igual que en Android | 18+ |
| iOS de respaldo (`--dart-define=SORBOS=false`) | No: solo Puntos, sin textos de tragos | Sí | Solo si Apple rechaza por 4.3. **Ver la sección (d)**: con esta build cambian las respuestas de alcohol |

✅ Desde el 11/12/2026, `codemagic.yaml` compila la build normal de iOS **sin** `SORBOS=false`, así que el binario coincide con las respuestas de abajo. El flag queda solo para la build de respaldo (sección d).

Contenido real que se declara (de `assets/content/es/` y `lib/core/consequences/`):
- **Tragos**: el juego indica a cada jugador cuántos tragos bebe, con "o agua" al lado. Es texto e icono dibujado (`DrinkToken`), sin marcas, fotos ni nombres de bebidas. Mensajes de moderación en bienvenida, al activar Tragos y en la ayuda. El contenido JSON no menciona alcohol (lo vigila `no_alcohol_text_test`).
- **Atrevido** (unas 130 cartas tras D25): actividad sexual **insinuada** ("acabar en la cama", "striptease", "esposas"). Nada explícito ni desnudos.
- **Picante** (activo de serie junto a Suave): ligues, ex, cuernos y celos.
- **Humor grosero leve**: por ejemplo yn132, gases. Sin insultos (lista negra del test).
- **Azar simulado**: en la Carrera de caballos se apuestan tragos (o puntos en el modo Puntos) sobre el caballo ganador, de 1 a 9 más el All-in. **Nada tiene valor, ni se compra ni se canjea; no hay dinero real.** Es el primer juego de la home.
- **Concursos**: Trivia y Geografía (el podio de la Copa sigue oculto, D26).
- **Sin Retos** como modo (D35).
- **v1.x:** sin red, cuentas, chat, anuncios, compras ni ubicación. La **Mesa** sigue apagada y pospuesta: no cambia nada de este cuestionario hasta B9/B10 (ver la sección de la Mesa).

---

## (a) Google Play · Cuestionario IARC + Público objetivo

### Lo que está confirmado y lo que no
- ✅ El cuestionario se rellena en Play Console > Contenido de la app; en el resumen aparece la clasificación calculada, PEGI incluida en Europa (Google, answer/9859655, ©2026, consultada el 11/12/2026).
- ✅ Hay que repetirlo cuando un cambio de contenido o funciones afecta a las respuestas (misma página, consultada el 11/12/2026). Tergiversar el contenido puede llevar a la retirada (answer/9898843 y answer/188189, consultadas el 27/11/2026).
- ✅ La política de contenido inapropiado no deja presentar de forma favorable el consumo excesivo, en atracón o en competición, ni animar a menores a beber (answer/9878810, ©2026, consultada el 11/12/2026).
- ❓ **IARC no publica el texto exacto de las preguntas.** Los bloques de abajo siguen la estructura habitual y **hay que cotejarlos con la pantalla**. Regla: *declarar el hecho tal cual, sin inflarlo ni quedarse corto*.

### Respuestas

| # | Bloque / pregunta (nombre ❓) | Respuesta | Por qué |
|---|---|---|---|
| 0 | Correo de contacto IARC | habinthegreat@gmail.com (el de la política y soporte, COMPLIANCE #1) | IARC envía el certificado a ese correo |
| 1 | Categoría | **Juego** ❓ (si aparece "Juego de cartas o de fiesta" o similar, esa) | Es un recopilatorio de juegos |
| 2 | Violencia (de cualquier tipo, sangre, armas) | **No** a todo | Ningún juego tiene violencia |
| 3 | Miedo / terror | **No** | — |
| 4 | Sexualidad: ¿referencias, insinuaciones o contenido sexual? | **Sí, insinuaciones o referencias sexuales.** **No** a desnudez, actos sexuales mostrados o descritos y contenido explícito | Nivel Atrevido. Es texto, sin imágenes |
| 5 | Lenguaje: palabrotas / lenguaje fuerte | **No** | Lista negra de insultos en todo el contenido |
| 6 | Humor grosero o soez (si se pregunta aparte) ❓ | **Sí, leve** | Alguna carta Atrevido y Picante (p. ej. gases) |
| 7 | Sustancias controladas: ¿referencias al alcohol? | **Sí** | Tragos es el modo por defecto tras el +18 |
| 8 | ¿Se muestra o se representa el consumo de alcohol? | **Sí** | El juego indica "N tragos" a cada jugador. Es texto e icono, sin fotos ni marcas. Si la pregunta habla solo de imágenes, contestar según el formulario y anotar la duda ❓ |
| 9 | ¿Anima o incita a consumir alcohol? ❓ | **Sí** | La mecánica le dice al jugador que beba. Contestar No sería quedarse corto |
| 10 | ¿Glorifica o premia el consumo excesivo? (si existe) ❓ | **No**, con la duda anotada ⚠️ | Hay "el doble" sin tope (D35), pero no hay ranking de quién bebe más (Copa oculta, D26), el agua está siempre al lado con el mismo peso y hay aviso de pausa. Es la respuesta más discutible: si la pregunta describe beber como competición o premio, contestar el hecho y avisar a Javier. Si Google objeta: tope en `resolveLoss` (COMPLIANCE #6) |
| 11 | Drogas / tabaco | **No** | Lista negra |
| 12 | Juegos de azar: ¿azar simulado / apuestas simuladas? | **Sí, apuesta simulada** | Carrera: se apuestan tragos o puntos **sin valor** sobre el caballo ganador; no se compran ni se canjean |
| 13 | ¿Apuestas con dinero real, premios reales o moneda canjeable? | **No** | Sin dinero real, sin compras, sin premios, nada canjeable |
| 14 | Interacción entre usuarios / chat / contenido de usuarios | **No** (Mesa apagada) | Todo en un solo móvil. Si algún día se publica la Mesa: "Sí", ver la sección de la Mesa |
| 15 | ¿Comparte la ubicación del usuario? | **No** | — |
| 16 | ¿Permite compras digitales? | **No** | — |
| 17 | ¿Acceso a internet sin restricciones / navegador? | **No** | Solo abre enlaces fijos en el navegador del sistema |
| 18 | ¿Es una app de apuestas reales, citas o chat anónimo? | **No** | — |

**Resultado esperado:** **PEGI 18 probable** ❓. Según pegi.info (consultada el 27/11/2026): referencias al alcohol, como mínimo PEGI 16; azar simulado al estilo casino, PEGI 18; insinuaciones sexuales solas, PEGI 12. No está confirmado que IARC trate la Carrera como "casino". Si sale PEGI 16 también vale: no inflar respuestas para forzar el 18. Si sale menos de 16, repasar las filas 7 a 9 y 12.

### Público objetivo y contenido (Play Console)

| Pregunta | Respuesta | Fuente |
|---|---|---|
| Grupos de edad objetivo | **Solo "18 años o más"** ✅ | Google, answer/9867159, consultada el 27/11/2026 |
| ¿Puede atraer a menores sin querer? (si lo pregunta) ❓ | **No**. Fiesta adulta con alcohol, sin personajes infantiles | — |
| Casilla "Restringir el acceso de menores" | **Recomendado: activarla.** Con alcohol por defecto es aún más coherente. No es obligatoria para Habinson según la política Age-Restricted (la exige a citas, apuestas reales y chat anónimo) | Google, answer/9867159 y answer/16302250, consultadas el 27/11/2026 |
| Anuncios | **No contiene anuncios** | — |
| Seguridad de los datos | **No se recogen ni se comparten datos** (Tragos no cambia esto: el +18 es una preferencia local) | COMPLIANCE #12 |

⚠️ Si se activa "Restringir el acceso de menores", los testers de la prueba cerrada tienen que ser mayores de 18. Avisarlo en `docs/store/mensaje_testers.md`.

---

## (b) App Store · Clasificación por edad (build normal con Tragos)

### Lo que está confirmado
- ✅ Escala **4+, 9+, 13+, 16+, 18+** desde el 24/07/2025 (Apple Developer News, id=ks775ehf).
- ✅ Tabla de "Age ratings values and definitions" (consultada el 11/12/2026, sin fecha visible, referencias a iOS 26): **Alcohol, Tobacco, or Drug Use or References**: Infrequent 13+, **Frequent 18+**; Simulated Gambling: Infrequent 13+, Frequent 18+; Sexual Content or Nudity: Infrequent 13+, Frequent 18+; Mature or Suggestive Themes: Infrequent 9+, Frequent 16+; Profanity or Crude Humor: Infrequent 9+, Frequent 13+; Contests: Infrequent 4+, Frequent 13+.
- ✅ Apple define esa pregunta de alcohol como referencias o representaciones del consumo de alcohol, tabaco u otras sustancias (misma página).
- ✅ El paso final permite **"Override to Higher Age Rating"** ("Set an app age rating", ©2026, consultada el 27/11/2026).
- ❓ Apple no define en la página qué cuenta como "Infrequent" y qué como "Frequent". Con Tragos como modo por defecto, en casi todos los juegos y en cada ronda, "Frequent" es la respuesta sincera.

### Paso 1 · In-App Controls

| Pregunta | Respuesta | Por qué |
|---|---|---|
| Parental Controls | **No** | Suave/Picante/Atrevido son una elección del grupo, no un control parental |
| Age Assurance | **No** | El "Tengo 18 o más" es una declaración del usuario, no una verificación de edad como las que pone Apple de ejemplo |

### Paso 2 · Capabilities

| Pregunta | Respuesta | Por qué |
|---|---|---|
| Unrestricted Web Access | **No** | Solo enlaces fijos, fuera de la app |
| User-Generated Content | **No** | Los nombres de jugadores son locales |
| Social Media | **No** | — |
| Social Media Disabled for Users Under 13 | **No / no aplica** | — |
| Messaging and Chat | **No** | — |
| Shared Location | **No** | — |
| Advertising | **No** | — |

### Paso 3 · Mature Themes

| Pregunta | Respuesta | Por qué |
|---|---|---|
| Profanity or Crude Humor | **Infrequent** | Humor grosero leve y ocasional, sin insultos (9+) |
| Horror/Fear Themes | **None** | — |
| **Alcohol, Tobacco, or Drug Use or References** | **Frequent (18+)** | Tragos es el modo por defecto tras el +18 y aparece en casi todas las rondas. **No contestar "None"** con la build normal: sería falso. "None" solo es posible con la build de respaldo (sección d) |
| Dating and Relationships | **No / None** | Apple lo define como funciones para conocer a personas reales o un compañero romántico virtual; no aplica. No confundir con los temas de Picante |

### Paso 4 · Medical or Wellness

| Pregunta | Respuesta |
|---|---|
| Medical or Treatment Information | **None** |
| Health or Wellness Topics | **No** |

### Paso 5 · Sexuality or Nudity

| Pregunta | Respuesta | Por qué |
|---|---|---|
| Mature or Suggestive Themes | **Frequent** | Picante (de serie) y Atrevido (16+) |
| Sexual Content or Nudity | **Frequent** (recomendado) | Apple incluye la actividad sexual insinuada; casi todo Atrevido lo es (18+) |
| Graphic Sexual Content and Nudity | **None** | Nunca es explícito. Otra respuesta deja la app "Unrated", y no se puede publicar |

### Paso 6 · Violence

| Pregunta | Respuesta |
|---|---|
| Cartoon or Fantasy Violence | **None** |
| Realistic Violence | **None** |
| Prolonged Graphic or Sadistic Realistic Violence | **None** |
| Guns or Other Weapons | **None** |

### Paso 7 · Chance-Based Activities

| Pregunta | Respuesta | Por qué |
|---|---|---|
| Gambling (dinero real) | **No** | Sin dinero real, compras ni nada canjeable |
| Simulated Gambling | **Frequent** | Apuesta simulada con tragos o puntos sin valor; la Carrera es el primer juego de la home (18+) |
| Contests | **Frequent** | Trivia y Geografía (13+) |
| Loot Boxes | **No** | — |

### Paso 8 · Age Categories and Override

- Edad calculada esperada: **18+** (Alcohol Frequent, Simulated Gambling Frequent y Sexual Content Frequent dan 18+ cada uno).
- Si sale 18+: **Not Applicable**. Si sale menos: **Override to Higher Age Rating → 18+**.
- **Made for Kids: no**.
- Age Suitability URL (opcional): vacía, o `privacidad.html` si dice "+18".

### Otras secciones de App Store Connect
- Privacidad de la app: "Data Not Collected" (sin cambios).
- Cifrado: `ITSAppUsesNonExemptEncryption = false` solo si el binario no lleva el cifrado de la Mesa (COMPLIANCE #17).
- Notas para el revisor: tienen que describir Tragos tal cual (+18, agua, moderación, recopilatorio). Las reescribe otro agente; deben coincidir con estas respuestas.

---

## (c) PEGI

- No se solicita aparte: PEGI llega a Google Play a través de IARC (answer/9859655 y answer/188189; pegi.info, consultadas el 27/11/2026). ❓ No hay página de PEGI que diga explícitamente que no hay otra vía para apps.
- Apple no usa IARC ni PEGI.
- Resultado esperado en Play: **PEGI 18** (o 16), descriptores **Drogas** (alcohol), **Juego/Apuestas** y **Sexo** ❓.

---

## (d) Build de respaldo de iOS sin alcohol (`SORBOS=false`)

Solo si Apple rechaza la build normal por 4.3(b) o 1.4.3 y Javier decide usarla (ver `docs/store/CHECKLIST_PUBLICACION.md`).
- Cambia **solo** el Paso 3: Alcohol, Tobacco, or Drug Use or References → **None**, porque con el flag no hay ningún texto de tragos al alcance del usuario (D35, "texto neutro").
- Lo demás se queda igual. La edad sigue en **18+** por Simulated Gambling y Sexual Content (Frequent).
- Hay que cambiar a la vez la ficha de iOS y las notas para el revisor (sin Tragos). No mezclar: una build sin alcohol con respuestas de alcohol, o al revés, es una incoherencia.
- ❓ Los literales de tragos siguen en el binario aunque no se puedan ver; Apple valora lo que ve el usuario, pero no hay confirmación oficial.

## La Mesa (sin cambios, sigue apagada)

Lo de la build con Mesa (B9/B10, 10/12/2026) sigue vigente y no se aplica ahora: IARC "Interacción entre usuarios: Sí", Data safety "No se recogen datos" por cifrado de extremo a extremo (plan B: "Nombre" efímero), Apple UGC/Chat/Location "No". Con D35, la Mesa juega en Puntos hasta su fase 4 (`cs:2`, +18 por móvil). Detalle: `docs/research/cumplimiento_mesa_b0.md` y COMPLIANCE #16.

---

## Qué rehacer y cuándo

| Cuándo | Qué | Dónde |
|---|---|---|
| **Antes de subir la build de Tragos a la prueba cerrada** | ❓ Si ya hay un cuestionario IARC enviado (con Sorbos opcional), compararlo con la tabla (a). Si alguna respuesta cambia, rehacerlo; Google pide repetirlo cuando cambia algo que afecta a las respuestas | Play Console > Contenido de la app |
| **Antes de pedir producción en Play** (la app está en prueba cerrada, Producción: 0 apps, comprobado por Javier el 11/12/2026) | Dejar rellenados **una sola vez**, con las respuestas de Tragos: IARC (tabla a), Público objetivo 18+ y "Restringir el acceso de menores". **Guardar el correo con el certificado IARC** y una captura del resumen | Play Console |
| **Antes del primer envío a Apple** | Cuestionario de la sección (b), con Alcohol **Frequent**. Captura del resumen | App Store Connect |
| Si Apple rechaza y se usa la build de respaldo | Cambiar solo el alcohol a **None** (sección d), con ficha y notas a la vez | App Store Connect |
| Si Google objeta "el doble" y se pone tope | Revisar la fila 10; el resto no cambia | Play Console |
| Si se añade contenido, un modo o la Mesa | Rehacer los dos cuestionarios | Las dos tiendas |

## Riesgos (de más a menos grave)

| # | Nivel | Riesgo | Arreglo propuesto |
|---|---|---|---|
| 1 | ⚠️ alto, asumido (D35) | **Apple rechaza por 4.3(b)** ("drinking games") o 1.4.3. Los envíos repetidos de ese tipo pueden llevar a la expulsión del programa | Build de respaldo (sección d). No reenviar varias veces seguidas. **Consultar con un profesional** antes de recurrir o reenviar |
| 2 | ⚠️ asumido (D35) | **Google objeta "el doble" sin tope** (consumo excesivo o en competición) | Tope en `resolveLoss` y reenviar (COMPLIANCE #6) |
| 3 | ✅ resuelto (11/12/2026) | Build sin alcohol con respuestas de alcohol y ficha de Tragos: `codemagic.yaml` ya no lleva `SORBOS=false` en la build normal | Nada. Si se usa la build de respaldo, cambiar a la vez cuestionario, ficha y notas (sección d) |
| 4 | ⚠️ | **Quedarse corto** en alcohol (filas 7 a 10 de Google, Paso 3 de Apple) o en sexo. Tergiversar puede acabar en retirada (Google) o rechazo (2.3.6) | Contestar como se propone |
| 5 | ⚠️ | **"Copa" también es una bebida** y la estética de casino atrae atención del revisor | Ver `docs/store/CHECKLIST_PUBLICACION.md` (qué no mostrar) |
| 6 | ❓ | Textos exactos de IARC no verificables; PEGI de la Carrera sin confirmar | Cotejar en pantalla, guardar certificado y captura; si no se está de acuerdo, recurrir ante IARC |

## Qué requiere a Javier o a un profesional

- **Javier:** rellenar los dos cuestionarios cotejando las filas ❓; activar o no "Restringir el acceso de menores" (recomendado sí); guardar el certificado IARC.
- **Profesional:** si Apple rechaza por 4.3(b) o 1.4.3, o si Google abre una acción de política, consultar antes de recurrir o reenviar.

## Fuentes

- Apple, Age ratings values and definitions (valores y edades; consultada el 11/12/2026, sin fecha visible): https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions
- Apple, Set an app age rating (override, Unrated; ©2026, consultada el 27/11/2026): https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating
- Apple Developer News, nuevas clasificaciones (24/07/2025): https://developer.apple.com/news/?id=ks775ehf
- Apple, App Review Guidelines 1.4.3, 2.3.6 y 4.3(b) (consultadas el 11/12/2026, sin fecha visible): https://developer.apple.com/app-store/review/guidelines/
- Google Play, Cuestionario de clasificación de contenido (repetir si cambian las respuestas; ©2026, consultada el 11/12/2026): https://support.google.com/googleplay/android-developer/answer/9859655
- Google Play, Content ratings (exactitud, recursos ante IARC; ©2026, consultadas el 27/11/2026): https://support.google.com/googleplay/android-developer/answer/9898843 y https://support.google.com/googleplay/android-developer/answer/188189
- Google Play, Inappropriate Content (alcohol; ©2026, consultada el 11/12/2026): https://support.google.com/googleplay/android-developer/answer/9878810
- Google Play, Público objetivo y contenido (©2026, consultada el 27/11/2026): https://support.google.com/googleplay/android-developer/answer/9867159
- Google Play, Age-Restricted Content and Functionality (consultada el 27/11/2026): https://support.google.com/googleplay/android-developer/answer/16302250
- PEGI, What do the labels mean? (consultada el 27/11/2026): https://pegi.info/what-do-the-labels-mean
