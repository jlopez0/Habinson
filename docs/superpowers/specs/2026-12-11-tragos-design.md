# Tragos: de "fichas" a bebida explícita (diseño)

Estado: **borrador pendiente de OK de Javier** (2026-12-11). Sustituye en lo que choque a D14, D15, D21, D28 y D31 (D31 solo en cuanto a Sorbos fuera de la Mesa). No es asesoría legal; fuente: informe de `habin:cumplimiento` del 2026-12-11.

## Intención y porqué
"Ficha" no dice nada a quien no sabe que equivale a un trago (los amigos de Javier lo saben, un jugador cualquiera no). Ejemplo: en la Carrera, "acertar gana el doble" en fichas no tiene sentido. Javier quiere que la app diga **tragos** abiertamente, con alcohol declarado en las dos tiendas, siempre que cumpla sus normas.

## Decisiones de Javier
- Modo **Tragos** es el **modo por defecto**, con +18 confirmado al empezar. Vocabulario: "tragos".
- **Retos desaparece** como modo.
- **"El doble" se queda, sin tope** (es núcleo; decisión de Javier 2026-12-11). Se asume que Google puede objetarlo en la primera revisión. Mitigaciones en lugar de tope: "trago" definido como sorbo, moderación junto a la apuesta, agua con el mismo peso visual, aviso (no bloqueo) tras un total alto en la ronda. **Plan B**: reponer el tope en `resolveLoss` (un solo sitio) y reenviar.
- Mensajes de moderación: sí.
- Icono nuevo de bebida (dibujado, sin emoji ni `Icons`) en lugar de la ficha (`ChipToken`) y del vaso con cifra (`SipToken`).
- Quien no confirme el +18 pasa a **Puntos** (modo neutro, marcador sin alcohol).
- La **Mesa** (multidispositivo) se refactoriza para soportar Tragos.
- Alcohol declarado en **Apple y Google** (se quita `SORBOS=false` en iOS).

## Metas / no metas
- Meta: una palabra clara para todos; pasar 1.4.3 y 4.3(b) de Apple y la política de alcohol de Play.
- No meta: que el beber sea el núcleo del producto. Habinson se presenta como **recopilatorio de juegos de fiesta**.
- Antimeta: presentar el beber como competición o exceso (Play) o animar a menores (Apple 1.4.3).

## Restricciones de cumplimiento (obligatorias)
- +18 confirmado antes de ver cualquier texto de tragos. Sin confirmar: Puntos.
- Alternativa de agua siempre visible junto a cada consecuencia en tragos (se retira "o reto" al desaparecer Retos).
- **Sin tope duro** (mantiene D28), con las mitigaciones de arriba; tope como plan B.
- Mensajes de moderación (beber con moderación, no conducir, nadie está obligado) en bienvenida, al activar Tragos y en ayuda.
- Ficha y capturas: recopilatorio de juegos, no "juego de beber". Sin marcas ni imágenes de consumo.
- iOS: cuestionario "Alcohol: Frequent" (18+); Google: IARC alcohol "Sí" en las tres filas, público 18+, casilla de restringir menores. Cambiar política, ficha, Data safety, IARC y notas del revisor **a la vez** (COMPLIANCE #16).

## Riesgo asumido
Cumplimiento valora **alto** el riesgo de rechazo en Apple por 4.3(b) (endurecida en junio de 2026) y riesgo para la cuenta si se reenvía varias veces. Respaldo: build sin alcohol con el flag de D15 (conservar el flag como interruptor de build, apagado por defecto). No reenviar varias veces seguidas.

## Enfoques considerados
1. **A. Renombrar solo textos** (Fichas→Tragos, borrar Retos). Rápido, pero deja la Mesa y el icono sin resolver.
2. **B. Refactor del modelo de consecuencias** (elegido): `ConsequenceMode` pasa a `tragos` (por defecto) y `puntos` (neutro); textos por modo centralizados; icono nuevo; tope tras doblar; Mesa con cs:2.
3. **C. Todo 18+ sin modo neutro.** Descartado por Javier: quien no confirma el +18 pasa a Puntos.

## Partes del cómo
- **Modelo**: el enum guardado hoy usa nombres `puntos`/`retos`/`sorbos` en `settings.consequenceMode.v1`. Migración: `sorbos` y `retos` y ausente → `tragos` solo si `adultConfirmed`; si no, `puntos`. `puntos` se mantiene. Sin cambiar la clave si basta con leer valores antiguos; si no, `.v2` con migración.
- **Retos fuera**: retirar `RetoPools`, `retos_filter`, `kUnReto`, ramas `retos` en textos de los juegos, y `retos.json` si nada más lo usa. El Infiltrado (D20) y los mazos que usan Retos se revisan caso por caso.
- **Icono**: nuevo `DrinkToken` (reemplaza `ChipToken` y `SipToken`) con 2–3 propuestas de estilo para elegir antes de generalizar.
- **Carrera**: apuesta en tragos, "el doble" sobre tragos, tope tras doblar. Quitar la Copa visible solo si Javier lo decide (D26).
- **Mesa**: valor nuevo `tragos` en el protocolo exige **`cs:2`** y cada invitado confirma su +18 **en su móvil** antes de recibir textos de tragos; sin confirmar, juega en Puntos. La Mesa sigue tras `--dart-define=MESA` y sin publicar, por lo que el cambio es posible antes de salir.
- **Textos**: `habin:redactor-es`, un solo vocabulario por modo (microcopy centralizado).

## Pendiente de decidir por el builder / Javier
- Total de ronda a partir del cual sale el aviso de pausa (no bloquea).
- Si el marcador es por partida o se reactiva la Copa (propuesta: por partida).
- Qué pasa en Mesa con jugadores mezclados (unos +18, otros no): propuesta, la mesa entera juega en Puntos si alguien no confirma.
- Estilo del icono.

## Fases propuestas
1. Modelo y migración de `ConsequenceMode`, retirada de Retos, tests.
2. Textos y moderación (todos los juegos), tope tras doblar.
3. Icono `DrinkToken` (con muestras).
4. Mesa `cs:2` con +18 por dispositivo.
5. Tiendas y documentación (COMPLIANCE, CUESTIONARIOS_EDAD, ficha, notas del revisor, decisions.md); `habin:revisor` al cerrar cada fase de riesgo.
