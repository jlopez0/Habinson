# Cumplimiento · Juego de datos reales y multijugador multidispositivo

Fecha: 02/12/2026. Responsable: `habin:cumplimiento`. **No es asesoría legal ni fiscal.** Es una lista de riesgos con el arreglo más sencillo que veo y lo que conviene consultar con un profesional.

Alcance: dos ideas de Javier que aún no tienen código.
1. Un juego con datos numéricos reales, como estadísticas de deportistas (p. ej. Zverev) o la población de los países.
2. Multijugador con varios móviles.

Se comparan con las restricciones de `CLAUDE.md` (100 % offline, sin cuentas ni analítica, los datos no salen del dispositivo), con `docs/COMPLIANCE.md`, `docs/store/CUESTIONARIOS_EDAD.md`, `docs/privacidad.html`, `docs/store/ficha_es.md` / `ficha_es_ios.md` e `ios/Runner/PrivacyInfo.xcprivacy`.

Leyenda: ✅ cumple · ⚠️ riesgo · ❌ incumple (o incumpliría tal como está hoy) · ❓ no verificable desde aquí.

---

## Resumen: riesgos de más a menos grave

| # | Estado | Riesgo | Arreglo más sencillo | Quién decide |
|---|---|---|---|---|
| 1 | ❌ (si se hace multijugador) | **Sorbos en partidas conectadas.** El +18 se confirma en el móvil anfitrión, pero los demás móviles pueden estar en manos de cualquiera. Además, un anfitrión Android con Sorbos podría mandar textos de "N sorbos" a un invitado iOS, cuya build se ha declarado a Apple con "Alcohol: None" (D15). | **Que el modo conectado solo admita Fichas y Retos.** El protocolo rechaza Sorbos y el cliente iOS convierte cualquier modo desconocido en Fichas. | Javier |
| 2 | ❌ (si se hace multijugador) | **Lo que se ha dicho a usuarios y tiendas deja de ser cierto.** La política dice que la información "nunca sale del dispositivo", la ficha dice "sin conexión" y los cuestionarios contestan "Todo se juega en un solo móvil, sin red" (CUESTIONARIOS_EDAD fila 14). Con varios móviles, los nombres viajan a otros dispositivos. | Antes de publicar el modo, actualizar a la vez la política, la ficha (Android e iOS), la Seguridad de los datos, la App Privacy, los dos cuestionarios de edad y `CLAUDE.md`. "Funciona sin internet" puede seguir siendo cierto con red local; "sin conexión" y "nunca sale del dispositivo" no. | Javier (además, la restricción dura de `CLAUDE.md` solo la puede cambiar él) |
| 3 | ⚠️ alto | **Datos de tenis de fuentes con licencia no comercial o con términos restrictivos.** Según fuentes secundarias, los datos de Tennis Abstract / Jeff Sackmann son CC BY-NC-SA 4.0. Sports-Reference pide permiso para crear herramientas con sus datos. Los datos oficiales de la ATP se licencian comercialmente (Sportradar). Extraer una parte sustancial de esas bases de datos choca con el derecho *sui generis* de la UE. | No importar ninguna base de datos deportiva. Escribir a mano una lista corta de hechos (decenas, no miles), cada uno verificado en al menos dos fuentes públicas y con fecha de corte. Mejor hechos "cerrados" (títulos de Grand Slam hasta 2025) que estadísticas vivas. | Javier (si se quiere un volumen grande de datos deportivos: **profesional**) |
| 4 | ⚠️ medio | **Nombres reales de deportistas en una app comercial.** En España, usar el nombre de una persona con fines publicitarios o comerciales es una intromisión ilegítima (LO 1/1982, art. 7.6). Una pregunta de trivia es informativa, pero el riesgo crece si el nombre aparece en la ficha, las capturas o el marketing, o si se mezcla con contenido Picante, Atrevido o Sorbos. | Solo nombre y dato, sin fotos ni logotipos. Ningún nombre real en la ficha, las capturas ni el icono. Las cartas de deportistas, siempre en Suave y nunca junto a consecuencias de beber. Nada que pueda resultar ofensivo. | Javier; **profesional** si algún nombre va a usarse en marketing |
| 5 | ⚠️ medio | **Permisos sensibles nuevos.** Nearby Connections en Android pide "Dispositivos cercanos" (Bluetooth y Wi-Fi) y, hasta Android 12L, **ubicación**. El minSdk actual es 24, así que muchos usuarios verían una petición de ubicación. iOS pide Red local y, con QR, cámara. Hoy el manifiesto de release no declara ningún permiso (COMPLIANCE #12). | Pedir los permisos solo al entrar en "Jugar con varios móviles", nunca al arrancar. Con textos claros (propuesta abajo). Unirse con un código de 4 letras en lugar de QR (sin cámara). Declarar `neverForLocation` cuando se pueda. | Javier (elegir tecnología) |
| 6 | ⚠️ medio | **Un relay propio rompe la restricción "sin red" y convierte a Javier en responsable o encargado del tratamiento** (RGPD, considerando 18). Supone servidor, IP de los usuarios, contrato con el hosting, política de privacidad con retención, Seguridad de los datos "recoge" y posible "Gameplay Content" en Apple. | Para la v1 del multijugador, **solo red local sin servidor**. El relay, si hace falta, en una decisión aparte con su propia revisión. | Javier; **profesional** si se monta el servidor |
| 7 | ⚠️ medio | **Afirmar datos falsos o desfasados.** La población y las estadísticas cambian, y cada fuente da cifras distintas. | Una fuente por categoría, fecha de corte en cada dato y un aviso visible ("Datos a 31/12/2025, fuente: ..."). Margen de acierto (±10 %) en lugar de cifra exacta. | Implementación (sin decisión) |
| 8 | ⚠️ bajo | **Contenido de usuarios entre dispositivos.** Si un jugador escribe texto libre que ven los demás (respuestas, nombres ofensivos), Google lo trata como UGC (moderación, denunciar, bloquear) y Apple 1.2 pide filtro, denuncia y bloqueo. | Lo único que viaja es el nombre del jugador, con la lista negra de insultos que ya existe. Sin chat ni texto libre compartido. | Implementación |
| 9 | ⚠️ bajo | **Atribución de las fuentes CC BY** (Banco Mundial, Eurostat, ONU) y la condición del Banco Mundial de no dar a entender que respalda la app. | Añadir las entradas a `assets/CREDITS.md` y a Créditos (plantilla abajo), sin logotipos. | Implementación |
| 10 | ❓ | **Nearby Connections depende de Google Play Services** (SDK cerrado). No he podido verificar si envía telemetría propia que haya que declarar, ni si interopera con iOS. | Comprobarlo en la documentación del SDK y con el manifiesto fusionado antes de elegirlo. | Implementación + revisor |

---

## A) Licencias y riesgo de los datos

### Marco general (no es asesoría)
- **Los hechos sueltos no tienen derechos de autor.** "Zverev mide X" o "España tiene N habitantes" no son obras. Lo que sí se protege es:
  - el **texto** con que se redactan (p. ej. la prosa de Wikipedia, que es CC BY-SA);
  - la **base de datos**, si hubo una inversión sustancial (derecho *sui generis*, Directiva 96/9/CE, art. 7; en España, Título VIII del Libro II del TRLPI, arts. 133 a 137). Prohíbe extraer o reutilizar una **parte sustancial**, o partes no sustanciales de forma repetida y sistemática. Dura 15 años y se renueva con cada inversión sustancial nueva. ❓ No he podido cargar el texto oficial ni de EUR-Lex ni del BOE en esta sesión; el resumen es el contenido conocido de esos artículos y hay que **verificarlo en el texto oficial** antes de apoyarse en él;
  - los **términos de uso** de la web de origen, que son un contrato aparte de la propiedad intelectual.
- Conclusión práctica: **cuanto menos se copie de una sola fuente y más se reescriba a mano, menos riesgo.** Unas decenas de hechos verificados y redactados por nosotros no es extraer una parte sustancial; importar un CSV de 50 000 partidos sí lo es.

### Fuente por fuente

| Fuente | Estado | Licencia / términos | Uso recomendado |
|---|---|---|---|
| **Wikidata** | ✅ | Los datos estructurados (espacio principal y propiedades) son CC0. No obliga a atribuir. Aviso de la propia página: los contribuidores aplican CC0 a lo que suben aunque no sean los titulares, y el pie dice que "pueden aplicarse términos adicionales". | Buena para población, superficie, altitudes y fechas. Atribución de cortesía en Créditos. **Contrastar cada cifra con la fuente primaria** (Wikidata enlaza la referencia de cada dato), porque puede venir de una base con derechos o estar mal. La cobertura de estadísticas deportivas es irregular. |
| **Banco Mundial (WDI)** | ✅ | Por defecto CC BY 4.0, con una condición añadida: no dar a entender que el Banco Mundial respalda tu uso ni usar su nombre o su logo con ese fin. Algunos indicadores son de terceros y no se pueden redistribuir sin su permiso: hay que mirar los metadatos de cada indicador. | Válido. Atribuir "Banco Mundial, World Development Indicators, CC BY 4.0", indicar si se han redondeado los datos y no poner su logo. |
| **ONU · World Population Prospects 2024** | ✅ (⚠️ alcance) | Las publicaciones y figuras de WPP 2024 dicen CC BY 3.0 IGO. ❓ No he podido confirmar en la página oficial de descargas que cubra todos los ficheros de datos. | Válido para población. Atribuir "Naciones Unidas, DESA, División de Población, World Population Prospects 2024, CC BY 3.0 IGO". Confirmar la licencia en la página de descarga. |
| **Eurostat** | ✅ (⚠️ excepciones) | Política de reutilización de la Comisión (Decisión 2011/833/UE). El contenido de la UE es CC BY 4.0 y se puede reutilizar comercialmente, **salvo** lo que procede de otras fuentes o lleva un aviso restrictivo. Pide indicar las modificaciones y un aviso de que Eurostat no es responsable. | Válido para datos de la UE. Atribuir "Fuente: Eurostat" e indicar si se ha redondeado. |
| **Wikipedia** | ⚠️ | El texto es CC BY-SA. Copiar frases o tablas obliga a atribuir y a compartir igual, igual que ya pasa con las preguntas `ot-` de Trivia (COMPLIANCE #9). | Usarla solo para **localizar** el dato y la referencia que cita. Redactar la pregunta a mano y tomar la cifra de la fuente primaria o de Wikidata. Así no hay compartir igual. |
| **Tennis Abstract / Jeff Sackmann (`tennis_atp`)** | ⚠️ alto | Según copias del README y webs que lo usan, CC BY-NC-SA 4.0: **no comercial** y compartir igual. ❓ No he podido abrir el repositorio original (404 en la URL conocida). | **Evitar.** Habinson es una app publicada en tiendas, y la cláusula NC choca con cualquier monetización futura. Además, compartir igual obligaría a publicar el conjunto derivado. |
| **Sports-Reference (FBref, Basketball-Reference...)** | ⚠️ alto | Su página de uso de datos (vista en buscador; la web devuelve 403 a clientes automáticos) dice que crear webs o herramientas con datos extraídos de sus sitios requiere su permiso. Desaconseja el scraping. | **Evitar** la extracción. Como mucho, comprobar a mano un dato suelto que también esté en otra fuente. |
| **ATP (atptour.com)** | ⚠️ / ❓ | No he podido leer sus términos de uso. Los datos oficiales de la ATP se licencian comercialmente a terceros (acuerdo con Sportradar, anexo oficial ATP). "ATP" y su logo son marcas. | No hacer scraping. Se puede **mencionar** "ATP" para describir un hecho ("número 1 de la ATP"), pero sin logo, colores ni estilo. Mejor no poner "ATP" en el título del juego ni en la ficha. |
| **APIs comerciales (Sportradar, API-Football, etc.)** | ❓ | Tienen sus propios contratos y suelen exigir conexión y clave. | Descartadas: chocan con la restricción "sin red" y meten secretos en el cliente. |

### Nombres reales de deportistas
- ⚠️ **Derecho a la propia imagen y al nombre (España).** La LO 1/1982 (art. 7.6) considera intromisión ilegítima usar el nombre, la voz o la imagen de una persona con fines publicitarios, comerciales o análogos. Las excepciones del art. 8 se refieren sobre todo a la **imagen** de personajes públicos en actos públicos y a la información, no a un uso comercial del nombre. La pregunta "¿Cuántos Grand Slam tiene X?" tiene un carácter informativo, como cualquier trivia, y el riesgo práctico es bajo. Pero **no hay una exención clara** para un producto comercial: si la app crece o el nombre se usa como reclamo, **consultar con un abogado**.
- Para bajar el riesgo:
  - Solo nombre y dato. **Sin fotos, siluetas, firmas, dorsales, escudos de clubes ni logotipos de torneos.**
  - **Ningún nombre real en la ficha, las capturas, el icono, el nombre del juego ni las notas de la versión** (aquí es donde más se parece a "fines publicitarios").
  - **Nunca juntar personas reales con Picante, Atrevido o Sorbos.** Por ejemplo, "bebe si aciertas cuántos títulos tiene X" es mala idea, y asociar a alguien con contenido sexual o con alcohol puede afectar a su honor (misma ley, art. 7.7).
  - Datos neutros y verificables. Nada de lesiones, vida privada, polémicas ni apuestas.
  - Preferir hechos históricos y cerrados. ❓ Ojo: la LO 1/1982 también protege a personas fallecidas a través de sus herederos (arts. 4 a 6); no lo he revisado en detalle.
- **Marcas**: nombres de torneos (Roland Garros, Wimbledon) y de ligas son marcas registradas. Citarlos para describir un hecho es lo habitual, pero no se deben usar como nombre de un juego ni con su grafía o logo. Apple 5.2.1 y Google (propiedad intelectual) vigilan sobre todo **metadatos e iconos**. Es la misma línea que ya se sigue con "Rosco"/"Pasapalabra".
- **Mecánica "¿más o menos?"**: la mecánica en sí es genérica. ❓ No he buscado juegos o programas con nombre registrado que la usen. No copiar el nombre ni el aspecto de ninguna app o programa concreto (p. ej. "The Higher Lower Game" o concursos de TV), en coherencia con la regla de `CLAUDE.md`.

### Atribución en `assets/CREDITS.md` y en Créditos (plantilla)
Una línea por fuente, con un formato coherente con lo que ya hay:

```
Datos de población: Naciones Unidas, DESA, División de Población, World Population Prospects 2024 (CC BY 3.0 IGO, https://creativecommons.org/licenses/by/3.0/igo/). Cifras redondeadas. Corte: 01/07/2025.
Indicadores: Banco Mundial, World Development Indicators (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/). Redondeado. El Banco Mundial no respalda esta app.
Datos de la UE: Eurostat (CC BY 4.0). Redondeado. Eurostat no es responsable del uso de los datos.
Otros datos: Wikidata (CC0), sin obligación de atribución.
Datos deportivos: elaborados a mano a partir de fuentes públicas, comprobados en al menos dos. Corte: 31/12/2025.
```

En `CREDITS.md`, además, por cada lote: la URL exacta, la fecha de descarga, el indicador o consulta usada, y los datos que **no** se han podido verificar marcados ❓ (según la regla de `CLAUDE.md`).

### No afirmar algo falso: fecha de corte
- Cada dato del JSON lleva `valor`, `unidad`, `fuente` (id de CREDITS), `fecha_corte` (ISO) y, si hace falta, `nota` ("estimación", "redondeado").
- La pregunta lleva la fecha **en el propio texto**: "Población de Portugal **en 2024**" o "Grand Slam de X **hasta el final de 2025**". Nunca "actual", "hoy" ni "ahora". En cifras que cambian a menudo (ranking, títulos en curso), mejor no usarlas.
- Pie fijo en la pantalla del juego: "Datos aproximados a [fecha], fuentes en Créditos".
- Responder con margen (más o menos, o ±10 %), no con la cifra exacta: reduce las discusiones si otra fuente da otro número.
- Un test que falle si algún dato no tiene `fuente` o `fecha_corte`, siguiendo el modelo de `content_test.dart`.
- Revisión anual o en cada versión: anotar en `docs/decisions.md` la fecha de corte vigente.

---

## B) Multijugador multidispositivo

### Opciones y su encaje

| Opción | Plataformas | ¿Internet? | Permisos | Encaje con "sin red" | Valoración |
|---|---|---|---|---|---|
| **Nearby Connections** (Google) | Solo Android (Play Services). ❓ Interoperabilidad con iOS sin verificar | No | Ver tabla de Android abajo: Bluetooth, Wi-Fi cercano y ubicación hasta API 32 | Compatible con "sin internet". No con "sin red" ni con "nunca sale del dispositivo" | ⚠️ Deja fuera iOS y añade una dependencia cerrada (fila 10) |
| **Multipeer Connectivity** (Apple) | Solo iOS | No | Red local (`NSLocalNetworkUsageDescription` + `NSBonjourServices`) | Igual que la anterior | ⚠️ Deja fuera Android |
| **Wi-Fi local propio** (TCP/UDP + mDNS/NSD, mismo router) | Android + iOS | No (solo red local) | Android: INTERNET (normal, se concede sin preguntar, pero **cambia el manifiesto, que hoy no la tiene**); `ACCESS_LOCAL_NETWORK` desde Android 17 si se apunta a SDK 37. iOS: Red local + Bonjour | Igual | ✅ La más neutra si hay un Wi-Fi compartido |
| **Punto de acceso de un móvil** (el resto se conecta a él) | Android + iOS | No (si el móvil no tiene datos activados, o aunque los tenga, la app no los usa) | Si lo crea la app: ❓ Android pide ubicación o `NEARBY_WIFI_DEVICES` (sin verificar); mejor que el usuario active el punto de acceso desde Ajustes | Igual | ✅ Funciona en una fiesta sin router, y la app no gestiona el punto de acceso |
| **Bluetooth (BLE) propio** | Android + iOS | No | Android: `BLUETOOTH_SCAN/ADVERTISE/CONNECT` (con `neverForLocation`) y ubicación hasta API 30. iOS: `NSBluetoothAlwaysUsageDescription` | Igual | ⚠️ Más complejo y lento; solo para mensajes pequeños |
| **Relay propio** (servidor en internet) | Todas | **Sí** | Android: INTERNET; iOS: ninguno | **Incompatible** con la restricción dura y con "funciona sin internet" | ❌ para la v1 (fila 6) |
| **QR para unirse** | — | — | Cámara (Android `CAMERA`, iOS `NSCameraUsageDescription`) | — | ⚠️ Evitable: un código de 4 letras o el descubrimiento automático |

**Recomendación**: Wi-Fi local o punto de acceso, con descubrimiento mDNS y código de sala, sin cámara ni servidor. Es la opción con menos permisos, funciona entre plataformas y sigue siendo cierto que "funciona sin internet".

### ¿Es "red local" compatible con lo que se ha dicho?
- **"Funciona sin internet"** (ficha línea 59, soporte, iOS línea 51): ✅ sigue siendo cierto.
- **"Sin conexión"** (ficha línea 30, `index.html`, testers): ⚠️ ambiguo; un usuario puede entender "sin ninguna conexión". Cambiarlo a "sin internet".
- **"Con un solo móvil"** (ficha, index, testers, notas de Apple): ❌ dejaría de describir todas las formas de jugar → añadir "o con varios móviles en la misma red".
- **Política de privacidad**: "Esta información nunca sale del dispositivo" ❌. Hay que añadir que, en el modo con varios móviles, el nombre del jugador y el estado de la partida se envían **directamente** a los otros móviles de la sala por la red local, que el desarrollador no los recibe y que no se guardan en los otros móviles al terminar (si es así; ver RGPD).
- **`CLAUDE.md`**: "100 % offline: sin red" es una restricción dura del proyecto. Cambiarla es una decisión de Javier: registrarla en `docs/decisions.md` y reescribirla, por ejemplo como "sin internet; red local solo en el modo con varios móviles".
- Las tiendas comparan los metadatos con la app (Apple 2.3; Google, metadatos engañosos). Lo que importa es la **coherencia**: actualizar todo a la vez.

### Permisos y textos de uso

**Android** (Nearby Connections, según su guía oficial; si se usan sockets propios, solo lo que aplique):

| Permiso | Versiones | En pantalla |
|---|---|---|
| `ACCESS_COARSE_LOCATION` / `ACCESS_FINE_LOCATION` | ≤ API 32 (fine desde 29) | "Ubicación". **Muy delicado en una app que dice que no recoge nada** |
| `BLUETOOTH_SCAN` / `ADVERTISE` / `CONNECT` | ≥ API 31 | "Dispositivos cercanos" |
| `NEARBY_WIFI_DEVICES` | ≥ API 33 | "Dispositivos cercanos" |
| `ACCESS_LOCAL_NETWORK` | ≥ API 37 si se apunta a SDK 37 y se usa Wi-Fi LAN | Red local |
| `ACCESS_WIFI_STATE`, `CHANGE_WIFI_STATE`, `BLUETOOTH`, `BLUETOOTH_ADMIN` | ≤ API 32 / ≤ 30 | No se muestran |

- Arreglo:
  - **Subir minSdk** no quita la ubicación (sigue haciendo falta hasta API 32). Por eso los sockets propios en Wi-Fi local evitan casi todo esto.
  - Si se usa Nearby, declarar `neverForLocation` donde la guía lo permite.
  - Pedir los permisos **solo** al pulsar "Jugar con varios móviles", con una pantalla previa que explique el motivo. Si se deniegan, el juego en un solo móvil sigue funcionando (Apple 5.1.2 prohíbe obligar a activar funciones del sistema para usar la app).
- Google Play revisa los permisos de ubicación. ❓ No he revisado la política vigente de "Permisos y APIs sensibles" para este caso: comprobarla antes de usar la ubicación.

**iOS**:
- `NSLocalNetworkUsageDescription` y `NSBonjourServices` (servicio `_habinson._tcp`) para Multipeer o mDNS (documentación de Multipeer Connectivity y nota técnica TN3179; ❓ no he podido cargar el cuerpo de la TN3179).
- `NSBluetoothAlwaysUsageDescription` solo si se usa BLE.
- `NSCameraUsageDescription` solo si se usa QR.

**Propuesta de textos** (para que `habin:redactor-es` los pula):
- Red local (iOS): "Habinson busca otros móviles en tu misma red wifi para jugar juntos. No se envía nada a internet."
- Dispositivos cercanos (pantalla previa en Android): "Para jugar con varios móviles, Habinson necesita encontrar los móviles de la sala. Solo se comparte el nombre de cada jugador y la partida, y nada sale a internet."
- Ubicación (si no hay más remedio, Android 12L o anterior): "Android pide este permiso para buscar móviles cercanos. Habinson no usa ni guarda tu ubicación."
- Cámara (si hay QR): "Para escanear el código de la sala. No se guardan fotos."

### Google Play · Seguridad de los datos
- La guía de Google define "recoger" como transmitir datos **fuera del dispositivo**, y no distingue si el destino es el desarrollador u otro móvil. No trata expresamente el caso entre pares (❓).
  - Hay una excepción para datos con **cifrado de extremo a extremo**, ilegibles para cualquiera salvo el emisor y el receptor.
  - El tratamiento **efímero** también tiene excepción, pero la propia página se contradice sobre si hay que declararlo en el formulario.
  - Las transferencias **iniciadas por el usuario**, cuando este espera razonablemente que se compartan, no cuentan como "compartir".
- Lectura prudente (❓, confirmarla en Play Console):
  - **Red local sin servidor y con cifrado de extremo a extremo** (Nearby y Multipeer cifran; con sockets propios habría que cifrar): lo razonable es seguir con "no se recogen datos". Anotar en `CHECKLIST_GOOGLE_PLAY.md` el porqué.
  - **Sin cifrado**: lo prudente es declarar "Información personal > Nombre" (❓ si un apodo cuenta) o "Actividad en apps > Otro contenido generado por el usuario", como recogido de forma efímera, no compartido y no obligatorio.
  - **Relay**: hay recogida. Como mínimo el nombre del jugador y la IP de forma efímera; retención y cifrado en tránsito.
- Si aparece INTERNET en el manifiesto, Google no obliga a declarar nada por ello, pero las respuestas tienen que seguir siendo ciertas.

### Apple · App Privacy
- Apple define "recoger" como transmitir datos fuera del dispositivo de forma que **tú o tus socios** podáis acceder a ellos más tiempo del necesario para atender la petición en tiempo real. Lo que se procesa solo en el dispositivo no cuenta. Para el multijugador, Apple pide declarar "Gameplay Content" (cuando se recoge).
- **Red local sin servidor**: el desarrollador nunca accede a los datos, así que **"Data Not Collected" sigue siendo defendible** ✅ (lectura razonada, no una afirmación literal de Apple sobre P2P ❓). `PrivacyInfo.xcprivacy` no cambia.
- **Relay**: si el servidor solo reenvía y no guarda nada, Apple da el ejemplo de la IP que se usa y no se conserva, que no se declara. En cuanto haya logs, salas persistentes o métricas: **Gameplay Content** y probablemente **Name**/User ID.
- ❓ Cifrado y exportación: hoy `ITSAppUsesNonExemptEncryption = false`. Usar el cifrado del sistema (Multipeer, TLS) suele quedar exento, pero un cifrado propio no. Comprobarlo antes de añadir cifrado a los sockets.

### RGPD
- Hoy, los nombres que el usuario escribe en su móvil son un tratamiento **doméstico** (RGPD, art. 2.2.c), y el desarrollador no trata nada (`cumplimiento_copa.md` #7).
- **Red local sin servidor**: los nombres pasan de un móvil a otro de la misma sala, sin intermediario. Sigue siendo razonable verlo como uso doméstico de los usuarios.
  - El considerando 18 recuerda que el RGPD **sí** se aplica a quien proporciona los medios cuando es responsable o encargado del tratamiento. Si el desarrollador no recibe ni controla los datos, el riesgo es bajo. ⚠️ ❓ No es una conclusión cerrada: **consultar si se quiere certeza**.
  - Minimización:
    - solo viajan el nombre o apodo y el estado de la partida;
    - los invitados **no guardan** los nombres ajenos al terminar (o se borran al salir de la sala);
    - nada de contenido "confesado" por persona (misma línea que D14 en Yo nunca);
    - cifrado si es posible.
- **Relay**: Javier pasa a ser **responsable del tratamiento**.
  - La IP se considera dato personal en la práctica de la UE. ❓ No he revisado la jurisprudencia en esta sesión.
  - Necesita: una base jurídica (ejecución del servicio solicitado), la política con la retención (p. ej. "la sala se borra al terminar o a las 2 horas"), un contrato de encargo con el hosting (mejor alojado en la UE), registro de actividades, posibles solicitudes de derechos y gestión de brechas.
  - **Consultar con un profesional antes de montarlo.**

### Cuestionarios de edad ya respondidos
| Pregunta | Hoy | Con multijugador en red local | Con relay |
|---|---|---|---|
| IARC: interacción entre usuarios / comparte contenido de usuarios (fila 14) | No | ❓ Si solo viajan nombres dentro de la sala y no hay texto libre, se puede defender "No", pero **revisarlo en pantalla**. Si hay texto libre entre móviles: **Sí** | **Sí** probable |
| IARC: comparte la ubicación (fila 15) | No | No (aunque se pida el permiso de ubicación, no se comparte) | No |
| Apple: User-Generated Content | No | No, si no hay texto libre compartido. Si lo hay: Sí, y entonces se aplica la 1.2 (filtro, denunciar, bloquear, contacto) | Probable Sí |
| Apple: Messaging and Chat | No | **No: no añadir chat.** Con chat se aplicaría además la política Age-Restricted de Google para chat anónimo (desde el 26/08/2026, ver CUESTIONARIOS_EDAD) | Igual |
| Clasificación resultante | PEGI 18 / 18+ | No cambia la edad: ya es la máxima | Igual |

- Si cambia alguna respuesta, **rellenar de nuevo** el cuestionario (Google lo exige cuando cambia el contenido; ver CUESTIONARIOS_EDAD) y actualizar `CUESTIONARIOS_EDAD.md`.

### Riesgo añadido del modo Sorbos (+18) en partidas conectadas
- ❌ **Confirmación de edad**: `adultConfirmed` vale para el móvil que la marca, no para los móviles de los invitados.
- ❌ **Cruce de plataformas**: la build de iOS se compila sin Sorbos y se declara "Alcohol: None". Si un anfitrión Android con Sorbos manda a un iPhone el texto "2 sorbos", el iPhone muestra alcohol en contra de lo declarado (D15) y de la 1.4.3 y la 4.3(b) de Apple.
- ⚠️ **Competición**: con varios móviles es más fácil que aparezcan marcadores de sorbos visibles para toda la sala. Google prohíbe presentar de forma favorable el consumo en competición o excesivo (COMPLIANCE #6, ya agravado al no haber tope desde D28).
- **Arreglo sencillo (recomendado)**: **el modo conectado no admite Sorbos.** En el protocolo, el anfitrión solo puede elegir Fichas o Retos, y el cliente trata cualquier modo desconocido como Fichas. Un test lo comprueba. Si algún día se quiere Sorbos conectado: confirmación +18 en **cada** móvil, alternativa de agua o reto en cada móvil, nada de marcadores de sorbos compartidos, y en iOS siempre en Fichas.
- **Formato `session.v1`**: el protocolo de red debe ser **independiente** de `session.v1`. Si se quiere guardar algo de la sesión conectada, hacerlo con `.v2` y una migración, según `CLAUDE.md`.

---

## Qué tiene que decidir Javier (por prioridad)

1. **¿Cambia la restricción "100 % offline: sin red"?** Si sí, ¿a "sin internet; red local solo en modo multimóvil"? Registrarlo en `docs/decisions.md`. Sin esta decisión no se puede empezar el multijugador.
2. **¿Sorbos fuera del modo conectado?** Es la recomendación. Lo contrario implica +18 en cada móvil y más riesgo de tienda.
3. **Tecnología**: Wi-Fi local o punto de acceso con mDNS (recomendado), Nearby/Multipeer (una sola plataforma cada uno) o relay (descartado para la v1).
4. **¿Texto libre entre móviles?** Recomendación: no, solo nombres con la lista negra. Si sí: moderación y cambios en los cuestionarios.
5. **Juego de datos**: ¿alcance? Recomendación: países (ONU, Banco Mundial, Wikidata) en la v1 y deportistas en un lote pequeño, escrito a mano y con fecha de corte. ¿Se acepta no usar Tennis Abstract, Sports-Reference ni ATP como fuente masiva?
6. **¿Nombres de deportistas en marketing?** Recomendación: nunca. Si se quisiera: **abogado**.
7. **Después de implementar** (antes de publicar): actualizar a la vez la política, las fichas (Android e iOS), las notas para Apple, la Seguridad de los datos, la App Privacy, los cuestionarios y `CREDITS.md`. Pasar por `habin:revisor` y una nueva revisión de `habin:cumplimiento`.

## Qué requiere a un profesional
- **Relay propio** (RGPD como responsable: contratos, retención, registro). Consultar antes de montarlo.
- **Uso masivo de datos deportivos** o cualquier acuerdo con un proveedor (licencias, derecho *sui generis*).
- **Nombres o imagen de deportistas** fuera de una pregunta informativa (ficha, capturas, publicidad).
- Opcional: confirmar que el P2P en red local sin servidor no convierte al desarrollador en responsable del tratamiento.

---

## Fuentes (consultadas el 02/12/2026)

- Wikidata, *Licensing* (CC0 para el espacio principal y las propiedades; avisos sobre datos importados; última edición 24/09/2026): https://www.wikidata.org/wiki/Wikidata:Licensing
- Banco Mundial, *Terms of Use for Datasets* (CC BY 4.0 por defecto, sin respaldo ni logo, excepciones de terceros; el resumen del buscador indica fecha 23/03/2018): https://www.worldbank.org/en/about/legal/terms-of-use-for-datasets y https://data.worldbank.org/summary-terms-of-use ; condiciones generales del sitio (modificadas el 25/07/2025): https://www.worldbank.org/en/about/legal/terms-and-conditions
- Naciones Unidas, DESA, *World Population Prospects 2024* (CC BY 3.0 IGO en las publicaciones; ❓ en los ficheros de datos): https://www.un.org/development/desa/pd/world-population-prospects-2024 y https://population.un.org/wpp/
- Eurostat, *Copyright notice* (CC BY 4.0, Decisión 2011/833/UE, excepciones, indicar modificaciones y aviso de no responsabilidad; sin fecha visible): https://ec.europa.eu/eurostat/help/copyright-notice y https://ec.europa.eu/eurostat/statistics-explained/index.php/Copyright/licence_policy
- Jeff Sackmann, `tennis_atp` (CC BY-NC-SA 4.0 según una copia del README y webs que usan los datos; ❓ no se pudo abrir el original): https://github.com/JeffSackmann/tennis_atp ; https://tennis-db.com/about ; https://ultimatetennisstatistics.com/about
- Sports Reference, *SR and Data Use* (hace falta su permiso para crear herramientas con datos extraídos; vista a través del buscador porque la web devuelve 403): https://www.sports-reference.com/data_use.html
- Sportradar, *Official ATP addendum* (datos oficiales de la ATP licenciados comercialmente): https://sportradar.com/official-atp-addendum/?lang=en-us ; términos de uso de atptour.com: ❓ no localizados.
- BOE, Ley Orgánica 1/1982, de protección civil del derecho al honor, a la intimidad personal y familiar y a la propia imagen (arts. 4 a 8; texto consolidado, última actualización 23/06/2010): https://www.boe.es/buscar/act.php?id=BOE-A-1982-11196
- Directiva 96/9/CE sobre bases de datos (arts. 7, 8 y 10; ❓ el texto no cargó, verificarlo): https://eur-lex.europa.eu/eli/dir/1996/9/oj ; TRLPI, RDL 1/1996, arts. 133 a 137 (❓ no se pudo leer el tramo): https://www.boe.es/buscar/act.php?id=BOE-A-1996-8930
- RGPD, Reglamento (UE) 2016/679, art. 2.2.c y considerando 18 (❓ el texto no cargó; resumen según el contenido conocido, verificarlo): https://eur-lex.europa.eu/eli/reg/2016/679/oj
- Google, *Nearby Connections: Get started* (permisos por nivel de API, `ACCESS_LOCAL_NETWORK` desde Android 17 / SDK 37; sin fecha): https://developers.google.com/nearby/connections/android/get-started
- Android Developers, *Bluetooth permissions* (`BLUETOOTH_SCAN/ADVERTISE/CONNECT`, `neverForLocation`, ubicación hasta API 30): https://developer.android.com/develop/connectivity/bluetooth/bt-permissions
- Apple, documentación de Multipeer Connectivity (`NSLocalNetworkUsageDescription`, `NSBonjourServices`): https://developer.apple.com/documentation/multipeerconnectivity ; TN3179 *Understanding local network privacy* (❓ el cuerpo no cargó): https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy ; foro de Apple, *Local Network Privacy FAQ* (sustituido por la TN3179): https://developer.apple.com/forums/thread/663874
- Google Play, *Data safety section* (definición de recoger y compartir, excepciones de cifrado de extremo a extremo, tratamiento efímero y acción del usuario; contradicción interna sobre lo efímero): https://support.google.com/googleplay/android-developer/answer/10787469
- Apple, *App Privacy Details* (definición de "collect", procesamiento en el dispositivo, IP no conservada, multijugador → Gameplay Content): https://developer.apple.com/app-store/app-privacy-details/
- Apple, *App Review Guidelines* 1.2, 2.3, 2.3.9, 5.1.1(ii)/(iii)/(v), 5.1.2, 5.2.1 y 5.2.2 (sin fecha visible): https://developer.apple.com/app-store/review/guidelines/
- Google Play, *User Generated Content* (definición, términos, denunciar y bloquear): https://support.google.com/googleplay/android-developer/answer/9876937
- Documentos del proyecto: `docs/COMPLIANCE.md` (#6, #9, #12), `docs/store/CUESTIONARIOS_EDAD.md` (filas 14 a 17, política Age-Restricted), `docs/privacidad.html`, `docs/store/ficha_es.md` (líneas 30 y 59), `docs/store/ficha_es_ios.md`, `docs/research/cumplimiento_copa.md` (#7).
