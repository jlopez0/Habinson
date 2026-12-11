# Ficha de tienda (es-ES) · Habinson · App Store (iOS)

**Revisión del 11/12/2026 (D35, fase 5 de Tragos).** La build de iOS ya **no** se compila con `SORBOS=false`: lleva Puntos y Tragos igual que Android, con alcohol declarado ("Alcohol, Tobacco or Drug Use or References: Frequent", 18+). La descripción es la misma que la de Google Play (`docs/store/ficha_es.md`); aquí cambian el subtítulo y las palabras clave, que solo existen en Apple.

Criterios (Apple 1.4.3, 2.3 y 4.3(b)):
- Recopilatorio de juegos de fiesta, no "juego de beber". Los tragos salen en un solo bloque, opcionales, con el +18, el agua y la moderación al lado.
- Ni marcas de bebida, ni "borrachera", ni beber como competición o reto de aguante.
- Ni "el doble" ni "haz tu apuesta" (recomendación pendiente de confirmar con Javier): la regla del doble se explica en la app y en las notas del revisor, no en la ficha ni en las notas de versión (`docs/store/CHECKLIST_PUBLICACION.md` §2).
- Sin la Mesa (no está en esta versión) ni la Copa de la noche (oculta, D26).

**Respaldo (D35):** si Apple rechaza por 4.3(b), la build sin alcohol (`--dart-define=SORBOS=false`) va con la variante sin Tragos de más abajo, el cuestionario de edad sin alcohol y sus notas del revisor. No reenviar varias veces seguidas.

## Título (máx. 30)

`Habinson: Juegos de fiesta` · 26/30.

## Subtítulo (máx. 30)

`Carreras, trivia e infiltrado` · 29/30.

## Descripción (máx. 4.000)

Unos 2.390 caracteres. Mismo texto que Google Play:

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

### Variante sin Tragos (solo para la build de respaldo `SORBOS=false`)

Sustituye el bloque "Qué hay en juego" por este:

```
Qué hay en juego
En la Carrera, El Infiltrado, ¿De quién es?, Cifras Locas, ¿Quién es más probable? y Yo nunca, cada ronda dice quién suma y quién resta. Se juega a Puntos, por honor: los puntos no tienen valor ni se compran. Nadie está obligado a nada.
```

## Palabras clave (máx. 100)

```
yo nunca,impostor,amigos,cartas,cultura,geografia,banderas,abecedario,preferirias,cifras,secretos
```

97/100. Sin espacios tras las comas y sin repetir palabras del título ("juegos", "fiesta") ni del subtítulo ("carreras", "trivia", "infiltrado"): Apple ya las indexa.

## Qué NO mostrar

### Palabras clave, subtítulo y texto promocional
- Ni "beber", "bebida", "trago", "tragos", "sorbo", "chupito", "shot", "copa", "copas", "alcohol", "borrachera", "drinking", "juego de beber" ni nombres o marcas de bebidas. El alcohol se declara en el cuestionario de edad y se explica en la descripción, nunca como reclamo de búsqueda.
- Ni "apuesta", "casino", "dinero" ni "retos" (el modo ya no existe) ni "fichas".
- Ni "Rosco", "Pasapalabra" ni marcas de terceros.

### Capturas
- Todas en **Puntos**: sin "N tragos o agua", sin el icono de trago (`DrinkToken`), sin el diálogo +18 ni el aviso de pausa.
- Ninguna imagen de bebida, vasos, botellas ni brindis.
- Sin cartas del nivel +18 ni la palabra "Atrevido".
- Sin la Copa de la noche ni su podio (D26) y sin la Mesa.
- Sin nombres reales: nombres de ejemplo.
- **Rehacer:** `01_home.png` muestra el selector "Fichas" de antes y las de la Carrera pueden llevar la ficha antigua. Repetirlas en Puntos.

## Notas de la versión (propuesta)

Mismo texto que Google Play (`docs/store/ficha_es.md`). Comprobar antes qué juegos son nuevos respecto a lo ya publicado en el App Store.

## Historial

- 11/12/2026 (revisión final de D35): fuera "haz tu apuesta" y "acertar vale el doble" de la descripción (CHECKLIST_PUBLICACION §2). Pendiente de que Javier lo confirme.
- 11/12/2026 (D35): la build de iOS pasa a llevar Tragos. Descripción igual que la de Android; subtítulo sin "retos"; palabras clave sin "infiltrado" (ya en el subtítulo) y con "cifras" y "secretos". La variante sin alcohol queda como respaldo.
- 01/12/2026 (D26): la Copa de la noche queda oculta. Si se reactiva, presentarla siempre como clasificación de la noche, nunca a secas, y no usar "copa" como palabra clave (suelta se lee como bebida).
