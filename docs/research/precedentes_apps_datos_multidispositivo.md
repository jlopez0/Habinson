# Precedentes en tiendas · juego de cifras, multimóvil y Sorbos

Fecha: 02/12/2026. Responsable: `habin:investigador-mercado`. Contrasta `docs/research/cumplimiento_datos_multidispositivo.md` con apps ya publicadas. **No es asesoría legal.**

Leyenda: V = verificado (abrí la ficha o la fuente); S = solo visto en resultados de buscador/agregador (no verificado); NE = no encontrado. Las etiquetas de privacidad y de edad las declara el desarrollador y las tiendas no las verifican (lo dice la propia Apple en la ficha). Las fichas de Google Play no se pudieron leer con la herramienta (devuelve solo el título), así que **todo lo de Android es S o NE**; lo verificado es sobre todo App Store.

## Decisión que informa
Si los 4 riesgos del informe de cumplimiento son "exagerados" porque otras apps ya lo hacen, y cuáles se rebajan.

## Resumen en 3 líneas
1. Hay precedentes claros de multimóvil sin cuentas con etiqueta "no recoge datos" (Jackbox, Spyfall) y de red local sin internet (Mobile Werewolf); eso rebaja el riesgo 2 y 4, pero no lo elimina: son etiquetas autodeclaradas y no prueban que Google/Apple las hayan revisado.
2. Los juegos de beber existen en tienda con 18+ (Picolo), pero **Apple trata los "drinking games" en la guía 4.3(b) como apps de baja calidad** y hay desarrolladores con rechazos; no encontré ninguno con Sorbos + multijugador conectado, así que el riesgo 1 se mantiene.
3. Para datos reales y nombres de deportistas hay muchas apps de cifras y de futbolistas, pero casi ninguna cita fuentes ni licencias; "otros lo hacen" no resuelve las licencias (riesgo 3), solo dice que las tiendas no suelen rechazarlo.

## (i) Juegos de estimación numérica y de datos reales

| App | Qué es / datos | Hecho verificado | Fuente y fecha de consulta | Estado |
|---|---|---|---|---|
| The Higher Lower Game (playhigherlower.com) | Comparar cifras reales | La web dice que usa "hechos públicos y estimaciones publicadas", que pueden variar entre fuentes, y remite a una página de metodología. No nombra fuentes ni licencias en la página "about". La página de metodología no la pude abrir (404). | https://playhigherlower.com/about (02/12/2026) | V (about) / NE (fuentes) |
| Quiz Game: Closest Intuition (SolidDevsKit, iOS) | Todas las respuestas son un número; gana quien más se acerca; modo supervivencia | 13+; con anuncios; etiqueta "datos para rastrearte" (ubicación, identificadores...); **no cita fuente de los datos**; sin valoraciones suficientes; v1.0.2 de 22/08/2025. | https://apps.apple.com/us/app/-/id6749609618 (02/12/2026) | V |
| Wits & Wagers: Trivia Party (iOS) | Adaptación del juego de mesa de respuestas numéricas | Reseñas de 2013 la describen como fiel al juego de mesa, con anuncios y compra para quitarlos; los derechos los compró Mattel en 2021 (según buscador). | https://toucharcade.com/2013/09/15/wits-and-wagers-trivia-party-review/ ; https://en.wikipedia.org/wiki/Wits_and_Wagers | S |
| Rouvie "Higher or Lower: Population" (Android) | Población de países | Su ficha afirma que banderas y población están "preparadas con un método preciso" sin decir cuál. | https://appgoblin.info/apps/com.Rouvie.higher_or_lower_country_population.higherorlowercountrypopulation | S (agregador) |
| Kahoot "type answer" / numéricas | | Solo pude confirmar la política de privacidad general, no el formato. | https://trust.kahoot.com/privacy-policy/ | NE (formato) |

Lectura: el género existe y se publica, pero **no encontré ninguna app que declare licencias o fuentes de sus cifras**; ni siquiera Higher Lower lo hace en su página principal. Es ausencia de evidencia, no prueba de que sea seguro.

## (ii) Multimóvil sin cuentas y cómo declaran privacidad

| App | Mecánica | Declaración verificada | Fuente y fecha | Estado |
|---|---|---|---|---|
| The Jackbox Party Pack (iOS) | Móviles como mandos vía web jackbox.tv + código de sala; la ficha dice "multijugador local" | 13+ (humor soez, temas maduros, referencias a alcohol). Etiqueta: "El desarrollador no recoge datos de esta app". 37 valoraciones, 2,9. | https://apps.apple.com/us/app/id971879034 (02/12/2026) | V |
| Jackbox, política de privacidad | | Actualizada 16/09/2026. Admite que **jackbox.tv usa cookies y píxeles** y registra IP y datos de uso; los nombres de juego pueden verlos otros; avisa de no escribir datos personales en campos libres. **Contraste:** la etiqueta de la app dice "no recoge" pero el mando web sí trata datos. | https://www.jackboxgames.com/privacy-policy (02/12/2026) | V |
| Spyfall: Social Deduction Game (Jeshwin Prince, iOS) | Salas con código de 6 caracteres, "en persona y online" | 4+; "El desarrollador no recoge datos"; solo 5 valoraciones; v1.0.1 de 25/08/2025. | https://apps.apple.com/us/app/id6748970148 (02/12/2026) | V (poco peso: app diminuta) |
| Mobile Werewolf (Hugo Delaunay, iOS) | Un móvil, o **varios móviles por red local**; "no hay multijugador online" | 4+; declara compras (vinculadas) y diagnósticos (no vinculados); 19 valoraciones. Es el precedente más parecido a lo que Habinson plantea. | https://apps.apple.com/app/id1504559806 (02/12/2026) | V |
| Kahoot | Se juega sin cuenta | Common Sense: no recoge datos personales de quien solo juega; sí con la función "Player Identifier". Ficha Play (agregador): 10 tipos de dato declarados. | https://privacy.commonsense.org/privacy-report/kahoot | S |
| Jackbox / Spyfall / Werewolf en Google Play (Data safety, PEGI/IARC) | | Las fichas no se pudieron leer. | | NE |

Lectura: en iOS hay precedentes con "no recoge datos" para multimóvil con códigos de sala y para red local. Matiz importante: Jackbox y Spyfall usan **servidores/internet**, no solo red local; Mobile Werewolf es el único verificado con red local pura, pero es una app pequeña. Ninguno demuestra que la etiqueta sea correcta (Jackbox es un ejemplo de lo contrario en su web).

## (iii) Apps con modo de beber

| App | Edad / privacidad | Multijugador | Fuente y fecha | Estado |
|---|---|---|---|---|
| Picolo (Marmelapp, iOS España) | **18+** (referencias frecuentes a alcohol, temas sexuales poco frecuentes); recoge uso y diagnósticos para analítica (no vinculados); 4,5 con ~8,9 mil valoraciones; compras y suscripciones; ficha dice v2.3.1 de 07/03/2023 | Se juega en un móvil (añades nombres); no hay red | https://apps.apple.com/es/app/picolo-juego-para-fiestas/id1001473964 (02/12/2026) | V |
| Picolo (Google Play, com.picolo.android) | Buscador: ~8 M de instalaciones, actualizada 19/05/2026; PEGI no confirmado; hay contradicción de fechas con la ficha de iOS (otra plataforma, no necesariamente error) | | https://appgoblin.info/apps/com.picolo.android | S |
| Drinking Game - Drinking Mate (iOS) | 18+ según buscador | Pasar el móvil | https://apps.apple.com/us/app/id1196741991 | S |
| Multiplayer Games for Drinking / Drink Em Up (iOS) | 17+ según buscador | Sin sala con código confirmada | https://apps.apple.com/us/app/id1480583929 | S |
| Woozy (iOS) | Sala con PIN por internet; reseña de 2017 | Una reseña dice que ya no está en Google Play, **sin motivo** | https://freeappsforme.com/woozy-app-review/ (la reseña es de 13/07/2017) | V (reseña) / motivo NE |

**Ejemplos negativos (anécdotas, no fuentes oficiales):**
- Guía de Apple 4.3(b): incluye los "drinking games" junto a Kama Sutra o apps de pedos entre las apps "mediocres, de baja calidad o poco esfuerzo" que no aportan valor, y avisa de que reenvíos repetidos pueden suponer la expulsión del programa. Texto sin fecha visible. https://developer.apple.com/app-store/review/guidelines/ (02/12/2026) V. La guía 1.4.3 prohíbe fomentar un consumo excesivo de alcohol (mismo enlace).
- Foro de Apple (2020 a 2021): un desarrollador cuenta que un empleado de Apple le dijo que los juegos de beber ya no se permitían y que no podía actualizar su app; otro tuvo 8 actualizaciones rechazadas sin motivo; mientras, Picolo y otros seguían publicados. https://developer.apple.com/forums/thread/649488 V (el hilo; lo que se dice es de segunda mano).
- Foro de Apple (09/2021): app rechazada solo por ser "juego de beber". https://developer.apple.com/forums/thread/689498 V (una sola voz, sin resolución).
- Google Play: la política prohíbe presentar de forma favorable el consumo excesivo, "binge" o de competición (sin fecha visible). https://support.google.com/googleplay/android-developer/answer/9878810 V. No encontré ningún caso documentado de retirada de una app de beber en Google Play: NE.
- No encontré ninguna app 18+ con Sorbos y **multijugador conectado** con su clasificación visible: NE.

## (iv) Trivia deportiva con nombres reales

| App | Qué hace | Fuente | Estado |
|---|---|---|---|
| KickOffer: Football Auction (Google Play) | Según el buscador, se declara independiente y no afiliada a clubes, ligas ni jugadores, y no usa fotos de jugadores ni escudos reales; usa nombres reales | https://play.google.com/store/apps/details?id=app.kickoffer (la ficha no cargó con detalle) | S |
| Who's the Player? / Football Players Quiz / Trivial Football Quiz (iOS) | Adivinar nombres de futbolistas reales (2000+); algunas con fotos de caras | https://apps.apple.com/app/id659336346 ; https://apps.apple.com/us/app/id552812663 | S |

No encontré retiradas ni reclamaciones documentadas por usar nombres de deportistas en trivia, ni apps que citen licencias de datos deportivos: NE. En España no busqué jurisprudencia (fuera de alcance).

## Conclusión: riesgo, precedente y efecto

| Riesgo del informe | ¿Precedente en tiendas? | Qué implica |
|---|---|---|
| 1. Sorbos en partidas conectadas, builds distintas Apple/Google | **No encontrado** para Sorbos + conectado. Parcial para beber 18+ (Picolo, V en iOS) y Apple 4.3(b) los mira con recelo | **Mantiene**, y añade un riesgo nuevo para la v1 actual: la regla 4.3(b) sobre "drinking games" conviene tenerla presente en la propia app aunque sea un recopilatorio con más juegos |
| 2. Actualizar privacidad / Data safety / IARC al pasar a red local | **Sí** (Jackbox, Spyfall con "no recoge"; Mobile Werewolf con red local) | **Rebaja** la dificultad (se puede declarar "no recoge" y aprobarse). **Mantiene** la obligación de coherencia: el caso Jackbox muestra una etiqueta que no cuadra con su política, y eso no es un modelo a imitar |
| 3. Licencias de datos deportivos y nombres | Parcial: hay muchas apps con cifras y nombres reales (V en iOS), pero **ninguna cita licencias** | **Mantiene**: que no se cite no significa que esté licenciado; la tienda no revisa derechos de bases de datos hasta que alguien reclama. Rebaja solo el riesgo de rechazo en revisión, no el legal |
| 4. Permisos Bluetooth / red local / ubicación | Parcial: Mobile Werewolf usa red local (V); la documentación de Google confirma que Nearby pide permisos en ejecución y sin ellos no se puede buscar | **Mantiene** (es técnico, no de aprobación); rebaja si se usa Wi-Fi local sin Nearby |

Aviso general: que otras apps estén publicadas **no garantiza** la aprobación. Apple rechaza por revisor y momento, y los hilos de foro muestran apps rivales publicadas mientras otras eran rechazadas. Las etiquetas autodeclaradas de las apps citadas no están verificadas por las tiendas.

## Huecos de esta investigación
- Google Play no se pudo leer: faltan Data safety y PEGI/IARC de todas las apps.
- Sin datos de España en nombres de deportistas ni casos de la AEPD.
- Páginas de metodología de Higher Lower y política de Spyfall: no accesibles.

## Fuentes (consultadas el 02/12/2026)
- https://playhigherlower.com/about
- https://apps.apple.com/us/app/-/id6749609618
- https://toucharcade.com/2013/09/15/wits-and-wagers-trivia-party-review/
- https://apps.apple.com/us/app/id971879034
- https://www.jackboxgames.com/privacy-policy
- https://apps.apple.com/us/app/id6748970148
- https://apps.apple.com/app/id1504559806
- https://privacy.commonsense.org/privacy-report/kahoot
- https://apps.apple.com/es/app/picolo-juego-para-fiestas/id1001473964
- https://appgoblin.info/apps/com.picolo.android
- https://freeappsforme.com/woozy-app-review/
- https://developer.apple.com/app-store/review/guidelines/
- https://developer.apple.com/forums/thread/649488
- https://developer.apple.com/forums/thread/689498
- https://support.google.com/googleplay/android-developer/answer/9878810
- https://developers.google.com/nearby/connections/android/get-started
- https://play.google.com/store/apps/details?id=app.kickoffer
- https://apps.apple.com/app/id659336346
