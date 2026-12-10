# Validación: juego de cifras (A) y modo multidispositivo (B)

Fecha: 2026-12-02 · Validador de ideas · Sin datos de mercado propios: lo que diga sobre competencia o demanda está **sin verificar** (pedir ficha a `investigador-mercado` si hace falta).

**Contexto que pesa**: la v1.0.0+2 **no está publicada**. Faltan la clave de subida, Pages/correo y la prueba cerrada de Google Play (12+ testers, 14 días), y el plazo del 1/12 ya ha pasado (`docs/research/release_estado.md`). Ya hay 8 juegos, entre ellos Trivia y Geografía. Restricción dura: 100 % offline.

## A. "¿Cuántos…?": estimación numérica, gana el más cercano

| Criterio | Nota | Justificación |
|---|---|---|
| Tiempo hasta publicable | 4 | Mecánica sencilla. Reutiliza jugadores, consecuencias y la infraestructura de quiz de Trivia y Geografía. Lo caro es el contenido, no el código. |
| Potencial de ingresos | 2 | No monetiza por sí solo. Es un juego más dentro de una app que aún no tiene ni usuarios ni modelo de ingresos. |
| Ventaja defendible | 2 | Formato conocido (tipo Wits & Wagers). Lo distintivo serían preguntas propias en español con humor de fiesta. |
| Encaje con stack | 5 | Flutter puro, `GameModule` y un JSON en assets, 100 % offline. |
| Mantenimiento | 3 | Las cifras "vivas" caducan (aces de Zverev, población). Hay que **congelarlas** con fecha ("a 2025") o limitarse a datos estáticos. |
| Riesgo tienda/legal | 4 | Los hechos no tienen derechos de autor, pero la redacción y las recopilaciones sí: hay que escribirlas uno mismo y citar la fuente por dato. Riesgo de "dato erróneo" si no se verifica. |
| Coste de oportunidad | 2 | Retrasar la v1 por un 9.º juego no aporta nada a la revisión de Play. |
| **Total** | **22/35** | |

**Veredicto A: AJUSTAR.** Para la v1.1, no para la v1. Recortes:
- **Una sola mecánica**: todos escriben su cifra en secreto (pass-and-play, teclado numérico oculto) y gana el más cercano. Desempate por distancia relativa (logarítmica), porque las cifras van de 10 a 10⁹. Más/menos, ordenar, rangos o apuestas de fichas quedan para después; la apuesta de fichas encaja con la Carrera, pero añade reglas.
- **Solo datos estables o fechados**, con la fuente en el JSON (`fuente`, `fecha_dato`) y las dudosas marcadas en `CREDITS.md`. Nada de estadísticas deportivas en curso salvo carreras ya cerradas.
- **60 a 80 preguntas iniciales** escritas por `contenido-fiesta`, verificadas una a una. No se inventan cifras.

## B. Modo multidispositivo (cada uno con su móvil)

| Criterio | Nota | Justificación |
|---|---|---|
| Tiempo hasta publicable | 1 | Hacen falta descubrimiento, emparejamiento, sincronización de estado, reconexión y salas. Son semanas, y en iOS y Android con permisos distintos. |
| Potencial de ingresos | 3 | Es lo que diferencia de verdad (Infiltrado y cifras secretas ganan mucho), pero sin evidencia de demanda. |
| Ventaja defendible | 3 | Es difícil de copiar bien sin servidor, aunque existen competidores con salas online (sin verificar). |
| Encaje con stack | 2 | Con servidor (FastAPI/Lambda + WebSocket) rompe el "offline". Sin servidor (Wi-Fi local o Nearby/Multipeer) son plugins nativos frágiles y no es el terreno de Javier. |
| Mantenimiento | 1 | Versiones cruzadas entre móviles, protocolo versionado, fallos de red en fiesta, soporte. |
| Riesgo tienda/legal | 1 | **Choca con una restricción dura**: "sin red" y "los datos no salen del dispositivo". Obliga a rehacer Data safety, la política de privacidad, permisos (red local y ubicación en Android para Nearby, red local en iOS) y COMPLIANCE. Con servidor, además, hay coste de AWS y moderación de nombres. |
| Coste de oportunidad | 1 | Es el desvío más caro posible con la v1 sin publicar. |
| **Total** | **12/35** | |

**Veredicto B: DESCARTAR por ahora.** No antes de tener la v1 publicada **y** datos de uso que lo pidan. Si algún día se hace, que sea solo local (sin servidor) y para un juego (Infiltrado), y que sea una decisión explícita de Javier que modifique la restricción "offline" en `CLAUDE.md` y `decisions.md`.

## Paso más pequeño para validar (≤1 semana, sin programar)
- **A**: escribir 20 preguntas con fuente y jugarlas en papel (cada uno apunta su cifra, se lee en voz alta) en una previa real de 4 a 6 personas. Hay que medir si se ríen o discuten (bien) o si se aburren con cifras imposibles (mal), cuántas rondas aguantan y qué tipo de dato funciona mejor. Si no aguantan 10 rondas, se descarta.
- **B**: en la misma previa, jugar El Infiltrado como hoy (pasando el móvil) y preguntar al final, en una línea: "¿habría sido mejor con vuestro móvil?". Además, contar si en las reseñas de 3 o 4 competidores se pide multidispositivo (ficha de `investigador-mercado`). Sin señal clara en las dos, se archiva.

## Orden recomendado
1. **Publicar la v1 primero**: clave de subida, Pages, AAB con el icono nuevo y abrir la prueba cerrada ya, porque los 14 días corren solos.
2. Durante esos 14 días, la prueba en papel de A (coste casi cero).
3. Si A pasa, entra en la v1.1 como 9.º juego (después de la revisión de Play).
4. B solo con datos de usuarios reales y como decisión explícita sobre la restricción offline.
