# Ficha de tienda (es-ES) · Habinson v1.0

**Desde el 27/11/2026 esta ficha es la de Google Play (Android).** La del App Store, sin Sorbos (build `SORBOS=false`), está en `docs/store/ficha_es_ios.md`.

Fuentes: `docs/PLAN_PUBLICACION.md` (Fase 6), `docs/CONTENIDO.md`, `docs/decisions.md`, `docs/privacidad.html` y los textos de la app (`lib/`). No describe nada que la app no haga.

## Título

`Habinson: Juegos de fiesta` · 26/30 caracteres (vale para Google Play y App Store).

## Subtítulo / descripción breve

- **Google Play (descripción breve, máx. 80):** `Ocho juegos de grupo con un solo móvil: trivia, retos, carreras y más` · 69/80.
  - Alternativa corta (la anterior): `Carreras, trivia y retos en grupo` · 33/80.
- **App Store (subtítulo, máx. 30):** `Carreras, trivia y retos` · 24/30.

## Descripción larga (Google Play)

Unos 2.100 caracteres con saltos de línea (límite: 4.000). Recuento a mano, línea a línea; margen de sobra.

Revisión del 25/11/2026:
- Revisión del 01/12/2026 (D26): la Copa de la noche queda oculta en la app (interruptor `kCupEnabled`). La ficha ya no la menciona: ni sección, ni podio, ni "se restan de la Copa". Carrera de caballos y El Infiltrado dicen en su pantalla de resultado quién gana y quién pierde fichas en esa ronda, sin marcador acumulado. Al reactivarla hay que restaurar el texto anterior (está en git).
- Revisión del 26/11/2026 (D14, opción C): la Copa solo recoge Carrera de caballos y El Infiltrado. Trivia, Geografía, Yo nunca y los mazos no suman. Se quita "Confiesa… o paga" y el modo "Puntos" pasa a llamarse "Fichas".
- Fuera "el mejor caballo" y "¿Te la juegas con un All-in?": evita superlativos y rebaja el tono de apuesta (COMPLIANCE R3). Se aclara que las fichas no tienen valor ni se compran.
- Títulos de sección en minúscula: Google desaconseja las mayúsculas sostenidas en los metadatos.
- Open Trivia DB se cita solo por la atribución que exige su licencia (CC BY-SA 4.0), no como reclamo.
- Los niveles se presentan como Suave y Picante más un modo opcional +18 genérico, sin nombrarlo ni describirlo (COMPLIANCE #7). El modo de consecuencias para mayores de edad no nombra la bebida: solo la alternativa, sin tope desde D28 (COMPLIANCE #6). La declaración completa está en `docs/store/cuestionarios.md`.

```
Habinson reúne ocho juegos para jugar en grupo con un solo móvil. Apuntáis los nombres, elegís juego y a jugar. Sin cuentas, sin anuncios y sin conexión.

Fichas en cada ronda
Carrera de caballos y El Infiltrado se juegan con fichas: al acabar cada ronda, la pantalla de resultado dice quién gana y quién pierde fichas. Las fichas no tienen valor ni se compran. No hay marcador acumulado: cada ronda empieza de cero.

Los juegos
- Carrera de caballos: elige un palo de la baraja, juega de 1 a 5 fichas y sigue la carrera hasta la meta.
- El Infiltrado: todos conocen la palabra menos uno, que solo sabe la categoría. Habla, sospecha y vota. Desde 3 jugadores, pasando el móvil.
- Trivia: cultura general con cuatro opciones por pregunta.
- Geografía: banderas, capitales, siluetas y mapas.
- Abecedario: una palabra por cada letra, de la A a la Z. Anota aciertos y fallos y repasa al final las palabras falladas.
- ¿Quién es más probable?: a la de tres, todos señalan. La carta dice lo que se juega.
- ¿Qué preferirías?: dos opciones, ninguna buena.
- Yo nunca: quien lo haya hecho, lo confiesa.

Tú eliges el tono
Las cartas y las palabras del Infiltrado se adaptan al grupo:
- Suave: para cualquier grupo.
- Picante: ligues, ex y celos, sin nada sexual.
- Modo +18: opcional y desactivado de serie. Solo se activa tras confirmar que todos sois mayores de 18.

Consecuencias a tu manera
Perder fichas significa lo que decidáis en Ajustes:
- Fichas (por defecto): se anotan en el resultado de cada ronda.
- Retos: un reto por evento, más fuerte cuanto más se pierde. La Carrera de caballos no se juega en este modo.
- Consecuencias opcionales +18, desactivadas de serie, y la alternativa de agua o reto siempre a la vista. Nadie está obligado a nada.

Pensada para la mesa
- Un solo móvil para todo el grupo.
- Funciona sin internet.
- Sin registro, sin anuncios y sin compras.
- Habinson no recoge datos: nombres y ajustes se guardan en tu móvil.

Habinson está pensada para mayores de 18 años. Juega con responsabilidad.

Algunas preguntas de Trivia proceden de Open Trivia DB (opentdb.com), CC BY-SA 4.0, traducidas y adaptadas al español.
```

## Variante con la Mesa (SOLO para el AAB de B9; no publicar antes)

Fecha: 10/12/2026 (B9, D29, D31, D32). **Las versiones 1.x sin Mesa siguen con el texto de arriba** ("sin conexión", "un solo móvil"). Al publicar el AAB con `--dart-define=MESA=true`, esa ficha deja de ser cierta y hay que cambiarla a la vez que la política (`docs/privacidad_mesa_borrador.html`), Data safety e IARC (COMPLIANCE #16, `docs/research/cumplimiento_mesa_b0.md` riesgo 1). Las tiendas comparan los metadatos con la app (Google, metadatos engañosos; Apple 2.3).

Cambios sobre la descripción larga (el resto no cambia):

| Dónde | Texto v1.x | Texto con Mesa |
|---|---|---|
| Descripción breve (máx. 80) | `Ocho juegos de grupo con un solo móvil: trivia, retos, carreras y más` | `Juegos de grupo para la mesa: con un móvil o cada uno con el suyo` · 65/80 (el recuento de juegos se actualiza con los que haya: con Cifras Locas son nueve) |
| Línea 1 | `...para jugar en grupo con un solo móvil. Apuntáis los nombres, elegís juego y a jugar. Sin cuentas, sin anuncios y sin conexión.` | `...para jugar en grupo, con un solo móvil o cada uno con el suyo. Apuntáis los nombres, elegís juego y a jugar. Sin cuentas, sin anuncios y sin internet para jugar.` |
| "Pensada para la mesa" | `Un solo móvil para todo el grupo.` / `Funciona sin internet.` / `Habinson no recoge datos: nombres y ajustes se guardan en tu móvil.` | `Con un solo móvil para todo el grupo, o cada uno con el suyo en la misma Wi-Fi.` / `No usa internet para jugar.` / `Sin registro, sin anuncios y sin compras.` / `Habinson no recoge datos: nombres y ajustes se guardan en tu móvil.` |

Bloque nuevo (después de "Consecuencias a tu manera"):

```
Cada uno con su móvil (opcional)
Abre una mesa en tu móvil y que los demás se unan con un código desde la misma Wi-Fi o desde tu punto de acceso. Funciona entre los móviles de la mesa, sin internet, sin cuentas y sin servidores. Solo viajan el nombre y la partida, cifrados. Está disponible en Cifras Locas y El Infiltrado; el resto de juegos se sigue jugando con un solo móvil. En la mesa se juega con fichas y retos.
```

Reglas para no desajustar la ficha:
- No decir "sin conexión" ni "100 % offline" (la Mesa usa la red local) ni "nunca sale del dispositivo". Decir "sin internet" o "no usa internet para jugar".
- No prometer "nadie puede leerlos": "cifrados" (riesgo 7 de B0.2).
- No nombrar alcohol ni Sorbos: en la Mesa no hay Sorbos (D31).
- La Mesa es opcional: no presentarla como necesaria. El Infiltrado y Cifras Locas deben decir "con un móvil o con la Mesa". Comprobar qué juegos soportan Mesa en la build final antes de listarlos.
- Capturas: una captura de la sala de espera de la Mesa sin nombres reales y sin Sorbos (pendiente de Javier tras B7.3).
- El juego de cifras se llama **Cifras Locas** (D32); "A ojo" era provisional y ahora es solo el nombre de la primera mecánica.

Notas de la versión (propuesta para la versión con Mesa):

```
Novedades:
- Nueva Mesa: juega cada uno con su móvil en la misma Wi-Fi. Opcional, sin internet y sin cuentas.
- Nuevo juego: Cifras Locas, con datos reales verificados y su fecha de corte.
```

## Palabras clave (solo App Store, máx. 100)

```
yo nunca,infiltrado,impostor,amigos,cartas,cultura,geografia,banderas,abecedario,preferirias
```

92/100 caracteres. Sin espacios tras las comas y sin repetir palabras del título ni del subtítulo (Apple ya las indexa). Sin marcas de terceros ni términos de alcohol.

## Notas de la versión 1.0

Prueba cerrada: ver `docs/store/notas_version_1_0.md`. Mensaje para testers y cuestionario de acceso a producción: `docs/store/mensaje_testers.md`.

Para producción (texto anterior, se mantiene):

```
Primera versión de Habinson:
- Ocho juegos de grupo: Carrera de caballos, El Infiltrado, Trivia, Geografía, Abecedario, ¿Quién es más probable?, ¿Qué preferirías? y Yo nunca.
- Resultado por ronda en Carrera de caballos y El Infiltrado: quién gana y quién pierde fichas.
- Niveles de contenido: Suave y Picante, más un modo opcional +18.
- Consecuencias a elegir: Fichas o Retos (en Retos no hay Carrera de caballos).
```

## Pendiente de decidir

- **Copa de la noche oculta (D26, 01/12/2026):** la ficha no la menciona. Si se reactiva (`kCupEnabled`, ver D26), restaurar la sección "La Copa de la noche", "se restan de la Copa", el marcador en "no recoge datos" y la línea de notas de versión (git: `git log -p docs/store/ficha_es.md`).
- Con la Copa activa, solo sumaban Carrera de caballos y El Infiltrado (D14, opción C); por eso la descripción no decía que "todos" los juegos cuentan.
- Capturas (Fase 6): sin cartas del modo +18 ni consecuencias del modo opcional para mayores de edad (COMPLIANCE #6 y #7).
- **Capturas tras D26 (rehechas el 01/12/2026):** `01_home.png` rehecha (Fichas, 4 jugadores de ejemplo, sin icono de la Copa); `04_copa_podio.png` retirada y sustituida por `04_yo_nunca.png` (carta Suave). Revisadas `02`, `05`, `06`, `07` y `08`: sin Copa, Sorbos ni Atrevido.
