# Ficha de tienda (es-ES) · Habinson · Google Play (Android)

**Revisión del 11/12/2026 (D35, fase 5 de Tragos).** La app ya no habla de "fichas" ni tiene Retos: tiene **Puntos** (sin alcohol) y **Tragos** (opcional, solo con +18 confirmado). Alcohol declarado en Google Play y App Store, ambos 18+. La ficha del App Store está en `docs/store/ficha_es_ios.md` y desde D35 lleva el mismo texto.

Fuentes: `docs/decisions.md` (D26, D28, D35), `docs/superpowers/specs/2026-12-11-tragos-design.md`, `docs/research/textos_tragos.md`, `lib/games/registry.dart` (diez juegos) y `lib/core/consequences/consequence_texts.dart`. No describe nada que la app no haga.

Criterios de esta versión:
- Habinson se presenta como **recopilatorio de juegos de fiesta**, no como "juego de beber". Los tragos salen en un solo bloque ("Qué hay en juego"), después de los juegos y con la moderación al lado.
- Nada de marcas de bebida, "borrachera", "chupito", "fondo", "aguantar", "el que más bebe" ni beber como competición o reto. Un trago se define siempre como un sorbo y siempre se nombra el agua.
- Ni "el doble" ni "haz tu apuesta" (pendiente de confirmar con Javier; es la recomendación de la revisión final de D35): la regla del doble se queda en la app y en las notas del revisor de Apple, no en la ficha ni en las notas de versión (`docs/store/CHECKLIST_PUBLICACION.md` §2).
- La Mesa (multidispositivo) no existe en esta versión: ni se nombra. Su variante está al final, sin publicar.
- La Copa de la noche sigue oculta (D26): ni se nombra.
- Títulos de sección en minúscula (Google desaconseja las mayúsculas sostenidas). Open Trivia DB se cita solo por la atribución que exige su licencia (CC BY-SA 4.0).
- Niveles: Suave y Picante más un modo +18 genérico, sin nombrarlo ni describirlo (COMPLIANCE #7).

## Título (máx. 30)

`Habinson: Juegos de fiesta` · 26/30.

## Descripción breve (máx. 80)

`Diez juegos de fiesta para el grupo, con un solo móvil y sin internet` · 69/80.

Sin tragos ni alcohol en la descripción breve: es lo primero que se lee y debe decir "recopilatorio de juegos".

## Descripción larga (máx. 4.000)

Unos 2.390 caracteres con saltos de línea. Recuento a mano, por bloques; margen de sobra.

```
Habinson reúne diez juegos de fiesta para jugar en grupo con un solo móvil. Apuntáis los nombres, elegís juego y a jugar. Sin cuentas, sin anuncios y sin internet.

Los juegos
- Carrera de caballos: elige un palo de la baraja y sigue la carrera hasta la meta.
- El Infiltrado: todos conocen la palabra menos uno, que solo sabe la categoría. Habla, sospecha y vota. Desde 3 jugadores, pasando el móvil.
- ¿De quién es?: cada uno escribe un secreto sin firma y el grupo adivina quién lo escribió.
- Cifras Locas: poblaciones, récords y alturas reales, siempre con la fecha del dato. Se juega a ojo, a más o menos o de farol.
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

Qué hay en juego
En la Carrera, El Infiltrado, ¿De quién es?, Cifras Locas, ¿Quién es más probable? y Yo nunca, cada ronda dice quién gana y a quién le toca. Vosotros elegís cómo se juega:
- Puntos: sin alcohol. Se suma y se resta por honor. Los puntos no tienen valor ni se compran.
- Tragos: opcional y solo para mayores de 18. Se activa tras confirmar que todos los presentes tenéis 18 años o más. Un trago es un sorbo, no un vaso, y cualquier trago se cambia por agua.
Nadie está obligado a beber. Cada uno va a su ritmo y, si bebes, no conduzcas.

Trivia, Geografía, Abecedario y ¿Qué preferirías? no apuntan nada: se juegan por el gusto de jugar.

Pensada para la mesa
- Un solo móvil para todo el grupo.
- Funciona sin internet.
- Sin registro, sin anuncios y sin compras.
- Habinson no recoge datos: nombres y ajustes se guardan en tu móvil.

Habinson es solo para mayores de 18 años. Juega con responsabilidad.

Algunas preguntas de Trivia proceden de Open Trivia DB (opentdb.com), CC BY-SA 4.0, traducidas y adaptadas al español.
```

Comprobar antes de publicar: que la build lleve los diez juegos de `registry.dart`. Si alguno se cae, se quita de la lista y se cambia "diez" aquí y en la descripción breve.

## Qué NO mostrar

### Capturas y gráfico de funciones
- Nada del modo Tragos: ni "N tragos o agua", ni el icono de trago (`DrinkToken`), ni el diálogo +18, ni el aviso de pausa. Las capturas se hacen en **Puntos**.
- Ninguna imagen de bebida, vasos, botellas, brindis ni marcas, tampoco en el gráfico de funciones.
- Sin cartas del nivel +18 ni la palabra "Atrevido" (COMPLIANCE #7).
- Sin la Copa de la noche ni su podio (D26, oculta).
- Sin la Mesa (no está en esta versión).
- Sin nombres reales de personas: nombres de ejemplo.
- **Rehacer:** `01_home.png` muestra el selector "Fichas" de antes y las de la Carrera (`02_carrera_pista.png`, `extra/carrera_*.png`) pueden llevar la ficha antigua. Hay que repetirlas en Puntos. Faltan capturas de ¿De quién es? y Cifras Locas (opcional).

### Texto y palabras clave
- Ni "beber", "borrachera", "chupito", "shot", "copas", "fondo", "aguantar", "juego de beber", "drinking game" ni nombres o marcas de bebidas.
- Ni "apuesta", "casino" ni "dinero" como reclamo (la Carrera apuesta a un palo, sin dinero).
- Ni "Rosco" ni "Pasapalabra", ni marcas de terceros.
- Ni "retos" (el modo ya no existe) ni "fichas".
- Google Play no tiene campo de palabras clave: esta lista aplica a título, descripciones y textos de capturas.

## Notas de la versión (propuesta para la versión con Tragos)

Comprobar con lo ya publicado qué juegos son nuevos para el usuario antes de pegarla.

```
Novedades:
- Qué hay en juego: Puntos, sin alcohol, o Tragos, opcional y solo para mayores de 18. Un trago es un sorbo y siempre vale agua.
- Adiós a las fichas y a los retos: todo se cuenta en puntos o en tragos.
```

## Variante con la Mesa (SOLO para el AAB de B9; no publicar antes)

Fecha: 10/12/2026 (B9, D29, D31, D32); ajustada el 11/12/2026 a D35. **Esta versión no lleva la Mesa**: el texto de arriba ("sin internet", "un solo móvil") es el bueno. Al publicar el AAB con `--dart-define=MESA=true`, esa ficha deja de ser cierta y hay que cambiarla a la vez que la política (`docs/privacidad_mesa_borrador.html`), Data safety e IARC (COMPLIANCE #16, `docs/research/cumplimiento_mesa_b0.md` riesgo 1). Las tiendas comparan los metadatos con la app (Google, metadatos engañosos; Apple 2.3).

Cambios sobre la descripción larga (el resto no cambia):

| Dónde | Texto sin Mesa | Texto con Mesa |
|---|---|---|
| Descripción breve (máx. 80) | `Diez juegos de fiesta para el grupo, con un solo móvil y sin internet` | `Juegos de fiesta para la mesa: con un móvil o cada uno con el suyo` · 66/80 |
| Línea 1 | `...para jugar en grupo con un solo móvil. Apuntáis los nombres, elegís juego y a jugar. Sin cuentas, sin anuncios y sin internet.` | `...para jugar en grupo, con un solo móvil o cada uno con el suyo. Apuntáis los nombres, elegís juego y a jugar. Sin cuentas, sin anuncios y sin internet para jugar.` |
| "Pensada para la mesa" | `Un solo móvil para todo el grupo.` / `Funciona sin internet.` | `Con un solo móvil para todo el grupo, o cada uno con el suyo en la misma Wi-Fi.` / `No usa internet para jugar.` |

Bloque nuevo (después de "Qué hay en juego"):

```
Cada uno con su móvil (opcional)
Abre una mesa en tu móvil y que los demás se unan con un código desde la misma Wi-Fi o desde tu punto de acceso. Funciona entre los móviles de la mesa, sin internet, sin cuentas y sin servidores. Solo viajan el nombre y la partida, cifrados. Está disponible en Cifras Locas y El Infiltrado; el resto de juegos se sigue jugando con un solo móvil. En la mesa se juega a Puntos.
```

Reglas para no desajustar la ficha:
- No decir "sin conexión" ni "100 % offline" (la Mesa usa la red local) ni "nunca sale del dispositivo". Decir "sin internet" o "no usa internet para jugar".
- No prometer "nadie puede leerlos": "cifrados" (riesgo 7 de B0.2).
- Hasta la fase 4 de Tragos (`cs:2`, +18 en cada móvil), la Mesa juega solo a Puntos: no nombrar tragos en el bloque de la Mesa. Si la fase 4 llega antes de publicar, cambiar la última frase.
- La Mesa es opcional: no presentarla como necesaria. Comprobar qué juegos soportan Mesa en la build final antes de listarlos.
- Capturas: una de la sala de espera sin nombres reales y en Puntos (pendiente de Javier tras B7.3).

## Historial

- 11/12/2026 (revisión final de D35): fuera "haz tu apuesta" y "acertar vale el doble" de la descripción y de las notas de versión (CHECKLIST_PUBLICACION §2). Pendiente de que Javier lo confirme.
- 11/12/2026 (D35): fuera "fichas", "Retos" y la línea "agua o reto"; entra el bloque Puntos / Tragos con moderación; diez juegos (se suman ¿De quién es? y Cifras Locas); descripción breve nueva.
- 01/12/2026 (D26): la Copa de la noche queda oculta y la ficha no la menciona. Si se reactiva (`kCupEnabled`), presentarla como clasificación de la noche en puntos y recuperar su sección desde git (`git log -p docs/store/ficha_es.md`).
- 26/11/2026 (D14): la Copa solo recogía Carrera de caballos y El Infiltrado.
- 25/11/2026: fuera "el mejor caballo" y "¿Te la juegas con un All-in?" (COMPLIANCE R3): sin superlativos y con el tono de apuesta rebajado.
