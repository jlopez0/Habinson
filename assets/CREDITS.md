# Origen de los recursos empaquetados

Registro de trazabilidad (COMPLIANCE.md #10, R1, R2). Lo marcado como **NO VERIFICADO** no se pudo comprobar y no debe darse por bueno sin revisarlo.
Los textos completos de las licencias MIT y OFL van en `assets/licenses/` y se muestran en la pantalla de Licencias de la app.

## Tipografías (SIL OFL 1.1)
Origen declarado: repositorio google/fonts (https://github.com/google/fonts). Licencias en `assets/licenses/`.
- Fredoka (variable, ejes wdth y wght), `ofl/fredoka` -> `assets/fonts/Fredoka[wdth,wght].ttf`. Copyright 2016 The Fredoka Project Authors (https://github.com/hafontia/Fredoka-One). SIL OFL 1.1 (`assets/licenses/Fredoka-OFL.txt`). Incorporada el 2026-12-16 (D36) y sustituye a Alfa Slab One, ya retirada.
- Figtree (variable), `ofl/figtree` -> `assets/fonts/Figtree[wght].ttf`. Copyright de los autores del proyecto Figtree.
- Fecha de incorporación: 2026-11-24 (commit 972fd04).
- **NO VERIFICADO:** la versión exacta y el commit de google/fonts de los que se copiaron los TTF no constan en el repositorio. Si hace falta, compararlos con la versión actual de google/fonts por hash.

## Iconos Phosphor (MIT)
- Archivos: `assets/fonts/Phosphor-Duotone.ttf` y `assets/fonts/Phosphor-Fill.ttf`. Incorporados el 2026-11-24 (commit 972fd04).
- Licencia: MIT, "Copyright (c) 2020-2021 Phosphor Icons" (`assets/licenses/Phosphor-MIT.txt`).
- **Origen verificado (2026-11-25, por hash SHA-256):** los dos TTF son idénticos byte a byte a `lib/fonts/Phosphor-Duotone.ttf` y `lib/fonts/Phosphor-Fill.ttf` del paquete `phosphor_flutter` 2.1.0 de pub.dev (https://pub.dev/packages/phosphor_flutter), comprobado contra la copia de la caché local de pub.
  - Duotone: `80e6f0d6fa8ce96a9933f48aaabddc592c5d2b52caf8f010a7e54a17c74084bf`
  - Fill: `a53f5d2630cab5e3b7536ecb9d69d71519a2190298c22b1f8d770dd37bc2940a`
- El paquete se retiró de `pubspec.yaml` porque no compila con Flutter 3.50 (`IconData` es `final`); solo se conservan las dos fuentes. Los códigos de glifo están en `lib/app/app_icons.dart`.
- **NO VERIFICADO:** la versión del repositorio upstream de Phosphor (phosphor-icons/web o /core, https://github.com/phosphor-icons) de la que `phosphor_flutter` 2.1.0 generó esas fuentes. El paquete de pub.dev es el único origen comprobado; no se inventa una versión del upstream.

## Sonidos (CC0 1.0, Kenney, https://kenney.nl)
Descargados de kenney.nl el 2026-11-25. Detalle en `assets/audio/LICENSE-Kenney-CC0.txt`. La atribución no es obligatoria (se da por cortesía).

| Archivo | Pack | Archivo de origen |
|---|---|---|
| `chip.ogg` | Casino Audio 1.1 (https://kenney.nl/assets/casino-audio) | chips-stack-1 |
| `chip_soft.ogg` | Casino Audio 1.1 | chip-lay-1 |
| `card.ogg` | Casino Audio 1.1 | card-slide-1 |
| `podium.ogg` | Music Jingles (https://kenney.nl/assets/music-jingles) | jingles_HIT15 |
| `tap.ogg` | UI Audio (https://kenney.nl/assets/ui-audio) | click1 |

### Sonidos de acierto y fallo (obra propia, generados por código)
`correct.wav` (arpegio de Do mayor, Do5-Mi5-Sol5-Do6, timbre de campanilla suave con eco ligero) y `wrong.wav` (dos notas descendentes y apagadas, Sol4-Mi4) los genera `tools/audio/gen_aciertos.mjs` por síntesis aditiva (ondas senoidales y envolventes calculadas, sin muestras ni código de terceros). Obra propia de Habinson, sin licencia de terceros; sustituyen a los jingles de Kenney usados antes (2026-11-26). Los usan Trivia y Geografía.

`guillermo_tell.ogg` es aparte: Obertura de Guillermo Tell (Rossini), grabación de la Banda de la Marina de EE. UU. ("Grand Scenes", 2000), obra del gobierno de EE. UU. en dominio público, vía Wikimedia Commons. **NO VERIFICADO:** la URL exacta del archivo en Commons no consta en el repositorio.

## Confeti (MIT)
Paquete pub.dev `confetti` 0.8.0 (https://pub.dev/packages/confetti), "Copyright (c) 2018 Felix Angelov", dependencia directa (`pubspec.lock`). Aviso en `assets/licenses/confetti-MIT.txt`.

## Paquetes de código (pub.dev)
- `cryptography` (Apache-2.0), https://pub.dev/packages/cryptography, dependencia directa (`pubspec.lock`). Licencia Apache 2.0 de su repositorio; sin recursos propios incluidos. **NO VERIFICADO:** texto de licencia no copiado a `assets/licenses/`.
- `wakelock_plus` (BSD-3-Clause), https://pub.dev/packages/wakelock_plus, dependencia directa (`pubspec.lock`). Licencia BSD de tres cláusulas de su repositorio. **NO VERIFICADO:** texto de licencia no copiado a `assets/licenses/`.

## Baraja española (CC BY-SA 3.0)
Las cartas de `assets/cards/` son recortes y reescalados de la baraja de Wikimedia Commons, **salvo 13 enteramente de obra propia** (`oros_1` a `oros_9`, `oros_11` y los caballos de bastos, copas y espadas) y la moneda de `oros_10` y `oros_12`, que también es propia (ver más abajo):
- "Baraja española completa.png", de Basquetteur (2014-05-18), obra derivada del trabajo de Germarquezm: https://commons.wikimedia.org/wiki/File:Baraja_espa%C3%B1ola_completa.png (2496 x 1595 px; cuadrícula de 12 x 5 huecos de 208 x 319 px).
- "Baraja española.svg", de Germarquezm: https://commons.wikimedia.org/wiki/File:Baraja_espa%C3%B1ola.svg
- Autoría: https://commons.wikimedia.org/wiki/User:Basquetteur y https://commons.wikimedia.org/wiki/User:Germarquezm
- Licencia de ambos archivos: CC BY-SA 3.0 (https://creativecommons.org/licenses/by-sa/3.0/), según la página de cada archivo (comprobado el 2026-11-25).
- Cambios: las 33 cartas de bastos, copas y espadas (menos los caballos) y las figuras de oros_10 y oros_12 están recortadas en cartas individuales y reescaladas (208 x 319 -> 300 x 460 aprox., misma proporción). Las cartas derivadas se comparten con la misma licencia (compartir igual).

### Reverso (`reverso.png`)
- Origen identificado (2026-11-25): "Reverso baraja española.svg", de Germarquezm (2013-02-02; versión actual optimizada por Smasongarrison el 2022-10-01), CC BY-SA 3.0: https://commons.wikimedia.org/wiki/File:Reverso_baraja_espa%C3%B1ola.svg . La página indica que incluye elementos de "Baraja española.svg".
- Cómo se identificó: mismo diseño (fondo azul marino `#28284e` del SVG, trama blanca de cruces, marco redondeado claro con borde gris), mismo tamaño nominal que cada carta de la baraja (208 x 319) y mismo acabado que las demás cartas de `assets/cards/`.
- **NO VERIFICADO:** comparación byte a byte o píxel a píxel (no había shell), ni si se recortó de "Baraja española completa.png" o se rasterizó desde el SVG. Ninguna de las dos vías cambia autor ni licencia. Historial de git sin revisar (`git log --follow -- assets/cards/reverso.png`).

### Elementos de terceros dentro de la baraja
Según la página de "Baraja española.svg" (consultada el 2026-11-25), incluye:

| Archivo de Commons | Autor | Licencia según su página |
|---|---|---|
| Coat of arms of Colombia (Regular use).svg | Milenioscuro | CC BY-SA 4.0/3.0/2.5/2.0/1.0. Aviso "Insignia": uso de símbolos oficiales restringido en muchos países |
| Héraldique meuble Penne.svg | Ssire | GFDL 1.2+ o CC BY-SA 3.0/2.5/2.0/1.0, a elegir |
| Lys thick.svg | Mercury13 | Dominio público (PD Mark) |
| Escudo de Pol.svg | SanchoPanzaXXI | GFDL 1.2+ o CC BY-SA 4.0 a 1.0, a elegir |
| Heraldique Meuble Epee Pointe en bas.svg | Archimatth | GFDL 1.2+ o CC BY-SA 4.0 a 1.0, a elegir |

- **NO VERIFICADO:** los "gráficos heráldicos de Wikipedia" que cita la página de "Baraja española completa.png": no enlaza archivos. Los seis archivos de la tabla anterior son los que consta que usa "Baraja española.svg"; no se ha comprobado en qué cartas concretas se ven (el escudo de Colombia y los adornos del as de oros original ya no están: ese as es de obra propia).
- Publicación (R2): `docs/creditos.html` con autoría, fuente, licencia, enlaces, cambios y esta lista. Las imágenes se sirven desde `docs/cartas/`, que debe ser una copia exacta de `assets/cards/` (si cambian las cartas, volver a copiarlas).

### Cartas de obra propia (sin atribución)
Las siguientes cartas son dibujos propios de Habinson, creados por código, sin copiar ni calcar nada de terceros. Sustituyen a las originales de Commons, que llevaban la cabeza de GNU (Free Art License, posible marca) en todas las monedas y un caballo atribuido a GnuBond (Aisleriot, posible GPL):
- `oros_1` a `oros_9`: monedas con rosetón de 8 puntas; as con laurel y cinta "HABINSON".
- `oros_10` y `oros_12`: la figura (sota y rey) sigue siendo de la baraja de Commons (CC BY-SA 3.0); solo la moneda de la esquina es propia.
- `oros_11`, `copas_11`, `espadas_11`, `bastos_11`: caballo con jinete propios (el caballo de la Carrera, `horseAsset`). Marco, esquinas redondeadas y números de esquina se conservan de las cartas anteriores.
- Regeneración: `powershell -ExecutionPolicy Bypass -File tools\gen_cartas_propias.ps1` (escribe `assets/cards/` y `docs/cartas/`; con `-Salida <carpeta>` solo prueba). Es idempotente.
- Licencia de las cartas propias: obra propia; las que conservan la figura de Commons (`oros_10`, `oros_12`) siguen en CC BY-SA 3.0 por ese material.

## Trivia (CC BY-SA 4.0)
Las preguntas con id `ot-` proceden de Open Trivia DB (https://opentdb.com), licencia CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/), traducidas y adaptadas. El resto son originales. Publicación (R2): las 48 `ot-` están en `docs/creditos.html` con su licencia. Si se añaden, quitan o cambian preguntas `ot-` en `assets/content/es/trivia.json`, actualizar esa página.

## Geografía
Natural Earth (dominio público, https://www.naturalearthdata.com) para siluetas y mapas; banderas de flagcdn.com / Flagpedia (https://flagpedia.net, dominio público según su web). **NO VERIFICADO:** fecha y versión de la descarga.

## Datos del juego de cifras (`assets/content/es/cifras.json`)
Las preguntas están redactadas para la app; las cifras son hechos tomados de las fuentes que cada dato cita (campos `fuente` y `url`), con fecha de consulta 2026-12-02 y fecha de corte visible en la carta. Cada dato se comprobó abriendo su fuente en dos pasadas independientes (A1.1 y A1.3, `docs/PLAN_MULTIDISPOSITIVO.md` §1.4).
- **Banco Mundial, Indicadores del Desarrollo Mundial (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/)**: `cf_0001` a `cf_0004`, `cf_0014`, `cf_0019`, `cf_0020` y `cf_0028`. Datos de https://data.worldbank.org, actualizados el 2026-11-11 en la consulta. Se han adaptado (redondeo y redacción de la pregunta).
- Se citan sin licencia de atribución específica: NASA, NIST, MedlinePlus (NLM), OMS, Eurostat, BOE, Congreso de los Diputados y Academia de Hollywood.
- **Guinness World Records** (`cf_0005`, `cf_0006`, `cf_0015`, `cf_0016`, `cf_0024` a `cf_0026`): retirados en D32 (sin verificar); sus ids no se reutilizan.
- **Cartas de año histórico** (`cf_0007`, `cf_0008`, `cf_0054`, `cf_0055`, `cf_0056`: Apolo 11, Constitución de 1978 y tres de Wikidata): retiradas por decisión de diseño en D33 (las fechas históricas no gustan en este juego, no por problemas de fuente); sus ids no se reutilizan.

### Ampliación A4 (`cf_0031` a `cf_0067`, consultadas el 2026-12-10)
Cada cifra se leyó en la fuente el 2026-12-10 (API o página oficial); la `nota` de cada carta guarda el valor exacto y la fecha de actualización de la fuente.
- **Banco Mundial** (CC BY 4.0): `cf_0031` a `cf_0037` (actualizado el 2026-11-11). Con estas, 15 datos del Banco Mundial (tope de D30).
- **Wikidata** (CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/): `cf_0048` a `cf_0062` (15 datos, tope de D30; `cf_0054` a `cf_0056` retiradas en D33). Se usa el valor preferente o, si no hay, el único con referencia.
- **Eurostat** (CC BY 4.0, política de reutilización de la Comisión Europea, Decisión 2011/833/UE): `cf_0066` (`nrg_ind_ren`) y `cf_0067` (`demo_pjanind`).
- **NASA, NSSDCA Planetary Fact Sheets** (obra del gobierno de EE. UU., dominio público): `cf_0038` a `cf_0044`.
- **NOAA Global Monitoring Laboratory**, CO₂ anual de Mauna Loa (dominio público; la NOAA pide citarlo): `cf_0045` y `cf_0046`.
- **NOAA Fisheries**, ficha de la ballena azul (dominio público): `cf_0047` (110 pies convertidos a metros).
- **USDA FoodData Central**, SR Legacy (CC0 1.0): `cf_0063` a `cf_0065`.

### Ampliación A4, segunda tanda (`cf_0068` a `cf_0102`, consultadas el 2026-12-10)
Mismo método: cada cifra se leyó en la fuente el 2026-12-10 y la `nota` guarda el valor exacto y la fecha de actualización. Con esta tanda el mazo llega a 90 cartas. Ninguna base supera el tope de 15 de D30 (Banco Mundial 15, Wikidata 15, NASA 15, NOAA 8, USDA 8, Eurostat 9).
- **FIFA**, resultados oficiales de los Mundiales (API pública de fifa.com, `api.fifa.com/api/v3/calendar/matches`): `cf_0068` a `cf_0071`. Son hechos deportivos (goles y partidos sumados de los resultados oficiales, sin tandas de penaltis); no se copia texto ni base de datos. FIFA no publica estos datos con licencia abierta: se citan como hecho con su fuente. Recuperan las cartas del Mundial 2010 que no tenían referencia en Wikidata.
- **Wilson et al. (2013), "Locomotion dynamics of hunting in wild cheetahs", Nature 498:185-189** (DOI 10.1038/nature12295, PMID 23765495): `cf_0072`. Se cita el dato del resumen de PubMed (93 km/h, velocidad máxima medida con collar GPS); el artículo no es de acceso abierto y no se copia texto.
- **USDA FoodData Central**, SR Legacy (CC0 1.0): `cf_0073` a `cf_0077` (valores leídos en la API de búsqueda de FDC).
- **NASA, NSSDCA Planetary Fact Sheets** (dominio público): `cf_0078` a `cf_0082`. `cf_0079` convierte 5772 K a grados centígrados; `cf_0082` dobla el radio ecuatorial.
- **NOAA Ocean Service** (`cf_0083`, `cf_0084`) y **NOAA Fisheries** (`cf_0085` a `cf_0087`), dominio público; pies convertidos a metros.
- **Wikidata** (CC0 1.0): `cf_0088` a `cf_0090`, solo valores con referencia.
- **Eurostat** (CC BY 4.0, Decisión 2011/833/UE): `cf_0091` a `cf_0097` (`demo_gind`, `env_wasmun`, `tour_occ_ninat`, `demo_find`, `nrg_ind_ren`, `isoc_ec_ib20`).
- **OMS**, ficha sobre actividad física: `cf_0098`. **Naciones Unidas**, página "About us": `cf_0099` y `cf_0100`. **NIST**, unidades de longitud (obra del gobierno de EE. UU.): `cf_0101` y `cf_0102`. Se citan como hechos con su fuente.
- **Descartadas en esta tanda**: kcal de la manzana (la API de USDA cortó por límite de peticiones antes de leerla), Óscar de "Todo a la vez en todas partes" y "El retorno del rey" (oscars.org devolvió 403), y longitud del Danubio, altitud del Mulhacén y del lago Titicaca (en Wikidata sin referencia o solo "importado de Wikipedia", o el tope de 15 ya cubierto).

## Dibujados para la app
Jockey, trofeo, fichas, boleto y medallas, y las cartas de oros y los caballos de la baraja (`tools/gen_cartas_propias.ps1`): código propio (`lib/app/mascot.dart`, `lib/app/app_icons.dart`). Sin recursos de terceros.
