# Plan: juego de cifras (A) y modo Mesa con varios móviles (B)

> **Histórico (nota del 11/12/2026).** Este plan es anterior a D35: donde habla de Fichas, Retos o Sorbos, hoy los modos son **Tragos** (+18) y **Puntos**. La Mesa juega provisionalmente en Puntos hasta su fase 4 (`cs:2`, +18 en cada móvil). Estado vigente en `docs/decisions.md` (D35) y `docs/COMPLIANCE.md` #16.

Estado (2026-12-09): **decidido.** D29 (Javier, multidispositivo solo entre los móviles de la mesa), D30 (juego de cifras) y D31 (Mesa) están en `docs/decisions.md`. Bloque A: A1–A3.4 hechos. Bloque B: fases B0–B10 en §5, sin empezar.

Resumen:
- **A. Juego de cifras** (nombre provisional "A ojo", id `cifras`): preguntas con respuesta numérica, 6 mecánicas, contenido verificado con fecha del dato. Sale **en un solo móvil** (pasar el móvil o a viva voz) en la v1.1. No depende de B.
- **B. Mesa** (cada jugador con su móvil): el móvil del anfitrión hace de servidor WebSocket en la red local (Wi-Fi de la casa o su punto de acceso), con el canal cifrado. Sin internet, sin servidor ni cuentas, sin Sorbos. Android primero, tras el interruptor `MESA` (apagado por defecto).
- Orden: A4–A5 (publicar la v1.1) tiene prioridad. B se puede desarrollar en paralelo porque no toca nada visible con `MESA=false`, pero solo se publica (B9) con la v1 ya en producción.

---

## Preguntas que estaban abiertas (cerradas)

| # | Pregunta | Decisión | Dónde |
|---|---|---|---|
| P1 | ¿La red local rompe "100 % offline"? | No: se permite la red local entre los móviles de la mesa; internet, servidores y relay siguen prohibidos. | D29 (Javier) |
| P2 | ¿Cifrar el canal o declarar "Nombre"? | **Cifrar**: X25519 efímero + HKDF-SHA256 (sal = código de mesa) + AES-256-GCM, con el paquete `cryptography`. El saludo en claro no lleva datos personales. Plan B: declarar "Nombre" efímero si `habin:cumplimiento` lo pide en B0.2. Ver §3.8. | D31 |
| P3 | Nombre público del juego. | "A ojo" provisional; lo cierra A3.3. | D30 |
| P4 | ¿Mecánicas con apuesta en Retos? | No (como D21). | D30 |
| P5 | ¿Mesa en iOS desde el principio? | No: Android primero (B9); iOS en B10, tras un iPhone real y la decisión de exportación de cifrado. | D31 |
| P6 | ¿Sorbos en la Mesa? | No: solo Fichas y Retos; el protocolo no admite otro modo. | D31 |
| P7 | ¿Texto libre entre móviles? | No: solo el nombre (1–16 caracteres), validado por el anfitrión, que puede quitar asientos. Sin chat. | D31 |
| P8 | ¿Primer juego en la Mesa? | El de cifras (ya es `TableGame`); luego El Infiltrado. | D31 |

---

## 1. Contenido de datos

### 1.1 Esquema (`assets/content/es/cifras.json`)
No se reutiliza `parsePrompts` (`lib/core/content/prompts.dart` solo admite campos de texto). Lleva su propio parser en `lib/games/cifras/cifras_data.dart`. La carpeta `assets/content/es/` ya está en `pubspec.yaml`: no hay que tocarlo.

```json
{
  "version": 1,
  "revisado": "2026-12-15",
  "items": [
    {
      "id": "cf_0001",
      "nivel": "suave",
      "categoria": "Geografía",
      "pregunta": "¿Cuántos habitantes tenía Filipinas?",
      "valor": 112729484,
      "unidad": "habitantes",
      "escala": "log",
      "decimales": 0,
      "fecha_dato": "2024-07",
      "volatil": "anual",
      "fuente": "Philippine Statistics Authority, censo 2024",
      "url": "https://...",
      "verificado": false,
      "verificado_el": null,
      "grupo": null,
      "nota": "EJEMPLO DE FORMATO: cifra sin verificar"
    }
  ]
}
```

| Campo | Tipo | Regla |
|---|---|---|
| `id` | `cf_NNNN` | Único y estable; los borrados no se reutilizan (igual que el resto del contenido). |
| `nivel` | `suave` / `picante` | Sin `atrevido`: los datos no lo necesitan y evita el +18. |
| `categoria` | lista cerrada | Geografía, Deporte, Historia, Ciencia, Cuerpo humano, Animales, Comida, Dinero, Cultura pop, Récords. |
| `pregunta` | texto | Termina en `?`. Redacción propia. Si el dato cambia con el tiempo, la pregunta **cierra el periodo** ("en la temporada 2024", "en el censo de 2020"). |
| `valor` | número > 0 | Años como número (1492). Porcentajes de 0 a 100. |
| `unidad` | texto plural | "habitantes", "aces", "km", "años", "%". |
| `escala` | `log` / `lineal` | `log` para magnitudes (población, aces, km): puntúa por proporción. `lineal` para años y porcentajes: puntúa por diferencia. |
| `decimales` | 0 a 2 | Cómo se muestra y redondea. |
| `fecha_dato` | `AAAA`, `AAAA-MM` o `AAAA-MM-DD` | **Se ve en la carta** antes de responder: "Dato de julio de 2024". Así todos estiman lo mismo y el envejecimiento se ve. |
| `volatil` | `fijo` / `anual` / `vivo` | `fijo`: no cambia (histórico o con periodo cerrado). `anual`: se actualiza cada año (población, PIB). `vivo`: cambia cada semana (estadísticas de carrera de un deportista en activo). `vivo` como mucho el 10 % del mazo: mejor reescribirlo como `fijo` con periodo cerrado. |
| `fuente`, `url` | texto, https | Fuente primaria (INE, ONU, Banco Mundial, federación oficial). Wikipedia solo como segunda comprobación. |
| `verificado`, `verificado_el` | bool, fecha | **El cargador descarta lo no verificado**: nunca llega a la app. |
| `grupo` | texto o null | Para la mecánica Escalera (fase A7): cartas comparables (misma unidad). Se puede rellenar desde ya. |
| `nota` | texto | Interno; la app no lo muestra. |

### 1.2 Envejecimiento
- La carta enseña `fecha_dato` antes de responder y la fuente al revelar ("Fuente: INE, 2024").
- `revisado` (cabecera) es la fecha de la última revisión del mazo. El test de contenido comprueba contra `revisado`, **no contra hoy**, para que el CI no se rompa solo con el paso del tiempo: `vivo` con `fecha_dato` de más de 6 meses antes de `revisado` → falla; `anual` con más de 24 meses → falla.
- Script `tools/cifras_caducidad.dart` (Dart puro, sin dependencias): lista los datos por antigüedad respecto a hoy. Se añade al `docs/store/CHECKLIST_GOOGLE_PLAY.md` como paso de cada versión.

### 1.3 Cantidad para el MVP
- **Piloto: 30** (para el motor y la UI). **MVP: 120 verificados** (100 Suave, 20 Picante; al menos 8 por categoría; como mucho 12 `vivo`). Objetivo v1.2: 300.
- Una partida son 8 rondas: 120 dan unas 15 partidas sin repetir.
- Picante = datos incómodos o pícaros con fuente seria (encuestas oficiales o académicas), nunca sexuales explícitos ni de alcohol. La lista negra de `test/content_test.dart` también se aplica aquí.

### 1.4 Verificación y licencias
1. `contenido-fiesta` escribe el dato con `fuente`, `url`, `fecha_dato` y `verificado: false`.
2. Una segunda pasada, en **otra sesión del agente** (no la que escribió el dato), abre la URL, confirma la cifra y la fecha y pone `verificado: true` y `verificado_el`. Si solo hay fuente secundaria, hacen falta dos fuentes que coincidan con un margen de ±1 %.
3. Javier revisa a mano una muestra aleatoria del 10 % (`tools/cifras_caducidad.dart --muestra 12`).
4. Licencias: los hechos no tienen derechos de autor, pero la redacción es propia y no se copian listas de preguntas de otras apps. Por el derecho sui generis de bases de datos de la UE, **como mucho 15 datos de una misma base** (p. ej. estadísticas de la ATP). Si la fuente pide atribución (Banco Mundial CC BY 4.0), se añade a `assets/CREDITS.md` y a Créditos.

---

## 2. Mecánicas del juego de cifras

Base común:
- Partida de **8 rondas** (`Ronda N`, sin total; regla del 2026-11-26). Mínimo 2 jugadores con cuadra; sin cuadra solo "a viva voz".
- Respuesta con teclado numérico y botones de escala **mil / millones / mil millones** (nadie teclea 112.729.484). Formato es-ES con punto de miles, con un formateador propio (sin añadir `intl`).
- **Distancia**: `log` → `d = |ln(respuesta / valor)|`; `lineal` → `d = |respuesta − valor|`. **Clavado**: `log` con error de ±2 % o menos; `lineal` con diferencia 0 (años de calendario), de 1 punto o menos (porcentajes) o de 1 año o menos (edades); cualquier otro `lineal` (metros, segundos, hijos por mujer...) con error relativo de ±2 % o menos, como en `log`.
- Cada ronda produce `Map<playerId, int> deltas`, como el Infiltrado. Lo negativo es "lo que te toca" y se muestra con `ConsequenceBanner` y `resolveLoss`.
- **Tope propio del juego**: nadie pierde más de 3 en una ronda (apuestas de 1 a 3). En Sorbos no hay tope global (D28), pero este juego no lo necesita.
- La Copa sigue oculta (D26): `scoresCup = false`. Como la app decide quién gana, se podría poner a `true` si vuelve la Copa.

| # | Mecánica | Reglas exactas | Puntuación (fichas) | Un móvil | Varios móviles | Prioridad |
|---|---|---|---|---|---|---|
| M1 | **A ojo** (la más cercana) | Cada uno da una cifra en secreto. Se revela el valor y se ordenan las distancias. | Más cercano +2 (clavado +3). Con 5 o más jugadores, el segundo +1. El más lejano −1 (con 3 o más jugadores y si no empatan todos). Los empatados comparten resultado. | Modo rápido: se dice en voz alta y, tras revelar, se toca quién se acercó más y quién se fue más lejos. Modo secreto: pasar el móvil. | Todos a la vez, revelado simultáneo. | MVP |
| M2 | **Más o menos** | La app muestra una referencia: `log` → valor × f, con f al azar en [0,4–0,8] ∪ [1,25–2,5]; `lineal` de años de calendario, edades y porcentajes → valor ± k, con k al azar de 3 a 30 años (o de 5 a 25 puntos); cualquier otro `lineal` usa la rama multiplicativa de `log`. Cada uno dice "Más" o "Menos". | Acierto +1; fallo −1. | A la de tres, pulgar arriba o abajo; se tocan los que fallan. Sin cuadra: solo revelar. | Voto secreto simultáneo. | MVP |
| M3 | **El farol** | Un Sabio que rota ve el valor real. Elige "Verdad" o "Farol" (la app propone una cifra falsa creíble, valor × f como en M2) y la app enseña a todos la cifra elegida. Los demás votan Verdad o Farol. | Quien acierta +1; quien falla −1. Sabio +1 por cada engañado (como mucho +3); si no engaña a nadie, −1. Mínimo 3 jugadores. | Solo el Sabio mira el móvil y luego lo enseña. Votos a la de tres, tocando a quien falla. | El valor solo llega al móvil del Sabio; votos secretos. | MVP |
| M4 | **Horquilla** (rango con apuesta) | Cada uno da su cifra central, elige un ancho (Fino ±10 %, Medio ±30 %, Ancho ×÷2; en `lineal`: ±2, ±5, ±15) y apuesta de 1 a 3. | Si el valor cae dentro: +apuesta × (Fino 3, Medio 2, Ancho 1). Si cae fuera: −apuesta. | Pasar el móvil (lento, pero funciona). | Natural: todos a la vez. | Fase A6 |
| M5 | **Carrera de cifras** (se apuesta a la respuesta de otro) | 1) Cada uno escribe su cifra en secreto. 2) Las cifras se ordenan como calles de caballos, con el nombre del autor, y hay una calle extra: "Todos se pasan". 3) Cada uno pone un boleto de 1 a 3 en la calle que cree más cercana **sin pasarse**. Gana la calle de la mayor cifra que no supera el valor. | Boleto ganador +apuesta × 2 (en "Todos se pasan", × 3). Autor de la calle ganadora +2. Boleto perdedor −apuesta. | No se ofrece (dos vueltas pasando el móvil es demasiado lento). | Encaja con la marca (hipódromo). | Fase C0 |
| M6 | **Escalera** (ordenar) | Salen 4 cartas del mismo `grupo` y se ordenan de menor a mayor. | +1 por posición correcta; +2 extra si están todas bien. Cooperativo con un móvil; individual con varios. | Arrastrar las cartas en un móvil. | Cada uno ordena en el suyo. | Fase A7 (necesita `grupo`) |

Cómo encaja con los modos de consecuencias:

| Modo | Qué pasa con un −N | Mecánicas que se ofrecen |
|---|---|---|
| Fichas | Se ve ±N en el resultado de la ronda y el total de la partida (en local, no en la Copa). | Todas |
| Retos | `kUnReto` con nivel `min(N, 3)` vía `RetoPools` (D20). Las ganancias no se muestran (D19: fuera de Fichas no se habla de fichas). | M1, M2, M3, M6. **M4 y M5 no** (P4, como D21). |
| Sorbos | N sorbos (1 ficha = 1 sorbo, D28), "o agua o reto" siempre visible. Solo con `adultConfirmed`. Como mucho 3 por ronda, por diseño del juego. | Todas |

---

## 3. Arquitectura multidispositivo

### 3.1 Opciones

| Opción | Coste | Riesgo | Reversibilidad | Android ↔ iOS | Permisos |
|---|---|---|---|---|---|
| (i) Nearby Connections (Android) / Multipeer (iOS) | Alto: no hay plugin de Flutter que una los dos; habría que escribirlo sobre la librería Swift de `google/nearby`, aún inmadura | Alto: depende de Google Play Services (no funciona en Huawei), SDK cerrado (hay que revisar su seguridad de datos) y Multipeer no habla con Nearby | Media | Solo con un plugin propio | Android 12+: `BLUETOOTH_SCAN/ADVERTISE/CONNECT`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_STATE`, `NEARBY_WIFI_DEVICES` (13+), ubicación en 12 o anterior. iOS: Bluetooth + red local + Bonjour. |
| **(ii) Anfitrión WebSocket en red local (Wi-Fi o punto de acceso del anfitrión) con código de sala** | **Bajo: todo con `dart:io` (`HttpServer`, `WebSocketTransformer`, `WebSocket.connect`), sin paquetes nativos** | Medio: Wi-Fi con aislamiento de clientes (bares, hoteles), segundo plano de iOS, permiso de red local de iOS | **Alta**: es una capa nueva; si se quita, los juegos de un móvil siguen igual | Sí (TCP estándar) | Android: `INTERNET` (normal, sin diálogo). iOS: `NSLocalNetworkUsageDescription` (diálogo la primera vez) y `NSBonjourServices` solo si se añade mDNS. |
| (iii) Bluetooth LE | Alto: el anfitrión debe ser periférico GATT (`flutter_blue_plus` solo es central) | Alto: unas 7 conexiones simultáneas en muchos Android, inestable, poco ancho de banda | Media | Sí | Android: `BLUETOOTH_*` (+ ubicación en 11 o anterior). iOS: `NSBluetoothAlwaysUsageDescription`. |
| (iv) Servidor relay propio | Medio en código, pero con coste recurrente (servidor, mantenimiento, abusos) | **Rompe "sin red/sin servidores"**: cambia la privacidad, la seguridad de datos, el RGPD y la ficha | Baja una vez publicado (los usuarios dependen del servidor) | Sí, en cualquier red | `INTERNET` |

**Recomendada: (ii).** Es lo más barato, lo único sin paquetes nativos ni permisos peligrosos, y funciona entre Android e iOS. Si no hay Wi-Fi, el anfitrión abre su punto de acceso: no hace falta tener datos para jugar.

Contrapartidas asumidas:
- Con una Wi-Fi pública con aislamiento no funciona: la app aconseja "Crea un punto de acceso en el móvil del anfitrión".
- En iOS, el diálogo de red local hay que aceptarlo; si se rechaza, se explica cómo activarlo en Ajustes.
- El anfitrión no puede bloquear la pantalla: se mantiene encendida mientras la mesa está abierta (`wakelock_plus`, BSD-3).

(i) y (iii) se descartan por coste y fragilidad. (iv) solo si Javier cambia P1 a "se permite internet" y algún día hace falta jugar a distancia.

### 3.2 Unirse a una mesa sin cámara ni descubrimiento
- El anfitrión abre `HttpServer` en un **puerto fijo, 47321** (si está ocupado, prueba 47322 y 47323), solo en la interfaz Wi-Fi o del punto de acceso, y solo mientras la mesa está abierta.
- **Código de mesa**: 3 letras sin ambiguas (sin I, O, Q) más el último octeto de la IP del anfitrión. Ejemplo: `KTR-37`. El invitado completa la subred con su propia IP (redes /24: casas y puntos de acceso de Android e iOS) y prueba los 3 puertos. Hay una opción avanzada para escribir la IP completa.
- El código de mesa no es la clave: la clave sale del intercambio X25519 de cada conexión (§3.8). Las 3 letras identifican la mesa y entran como sal en la derivación, así que un código equivocado hace fallar el descifrado y el anfitrión responde `rechazo: codigo`. Tras 5 fallos seguidos desde la misma IP, el anfitrión deja de aceptarla durante 30 s.
- Más adelante (fase C3): descubrimiento mDNS con `bonsoir` (MIT) para ver las "Mesas cerca". El QR no hace falta: el código es corto y leerlo pediría permiso de cámara.

### 3.3 Anfitrión autoritativo (no pares)
- El móvil anfitrión ejecuta el motor puro del juego, que es el mismo que usa el modo de un móvil. Los invitados solo envían **intenciones** y reciben su **vista**.
- **Proyección por asiento**: `viewFor(state, seat)` = parte pública + parte privada de ese asiento. Lo secreto (la palabra del Infiltrado, el valor que ve el Sabio, las respuestas antes del revelado) solo viaja al móvil de su dueño.
- El anfitrión también es un asiento. Su pantalla muestra solo su vista, nunca el estado entero. Que pueda hacer trampas leyendo la memoria es aceptable en un juego de fiesta.
- Por qué no pares: no hay consenso que resolver, hay un solo sitio que valida y es fácil de probar con tests.

### 3.4 Protocolo `mesa` v1
Mensajes JSON en frames de texto WebSocket. Siempre se envía una **instantánea completa de la vista** (menos de 5 KB), nunca diferencias: así reconectar es trivial y nada se desincroniza.

```
Sobre: {"p":1, "t":"<tipo>", "s":<seq>, "b":{...}}

En claro (texto JSON; sin datos personales)
  Invitado → anfitrión
    hola     {app:"1.2.0+7", protos:[1], cs:[1], pk:"<X25519 base64>"}
  Anfitrión → invitado
    clave    {cs:1, pk:"<X25519 base64>"}
    rechazo  {motivo: "version"|"llena"|"en_partida"|"codigo"|"espera"}

Cifrado (frame binario = AES-256-GCM del sobre JSON; ver §3.8)
  Invitado → anfitrión
    presentar {nombre, token?, juegos:{"cifras":1,"infiltrado":1}}
    accion    {id:"<uuid>", juego, gv, tipo, datos}   // id: el anfitrión descarta duplicados
    adios     {}
  Anfitrión → invitado
    bienvenida   {asiento, token}
    mesa         {asientos:[{id, nombre, color, conectado}], juegosComunes:[...], modo:"puntos"|"retos", enPartida?:true, juego?:"<id>"}
                 // enPartida/juego (B6.2): solo se envían con la partida en marcha; ausentes = sala. Compatible hacia delante, sin cambiar p:1
    vista        {juego, gv, n, fase, publico:{...}, privado:{...}}   // n = versión del estado
    error_accion {id, motivo}
    quitado      {}                                   // "Quitar de la mesa"
    fin          {motivo}
```

- Ping: el de `dart:io` (`WebSocket.pingInterval = 5 s`), no un mensaje propio.
- **Modo**: el anfitrión solo envía `puntos` o `retos`. El invitado trata cualquier otro valor como `puntos` (test en B1.2). Sorbos no existe en la Mesa (D31).
- **Nombre**: de 1 a 16 caracteres, sin saltos de línea ni caracteres de control. Lo recorta el anfitrión. Si está repetido, se le añade " 2".
- **Versionado**: `p` es la versión mayor del protocolo y `cs`, la suite de cifrado. `hola`, `clave` y `rechazo` van en claro y **no cambian nunca**, para que un invitado con una versión antigua reciba siempre un "Actualiza la app" legible. Cada juego tiene su propia `gv`. El anfitrión solo ofrece los juegos que todos los asientos tienen con la misma `gv` (`juegosComunes`).
- **No reversible tras publicar**: el formato de `hola`/`clave`/`rechazo`, el significado de `p:1` y de `cs:1`, y el formato del código de mesa. Cambiarlos exige `p:2` (o `cs:2`) y seguir aceptando `p:1` mientras haya instalaciones antiguas.
- Los mensajes de ejemplo se congelan como fixtures (`test/mesa/fixtures/*.json`) y un test comprueba que se siguen leyendo.

### 3.5 Desconexiones
| Caso | Qué pasa |
|---|---|
| Un invitado pierde la conexión (pantalla bloqueada, Wi-Fi) | Ping cada 5 s; a los 15 s sin respuesta, el asiento sale como "desconectado" (gris). Se conserva toda la partida. El invitado reconecta solo, con su `token` (guardado en memoria y en `mesa.token.v1` durante 2 h), y recibe la vista actual. |
| Falta la acción de alguien | Cada fase con respuesta tiene un botón del anfitrión, "Seguir sin Ana" (activo a los 20 s o con Ana desconectada). Quien no responde no puntúa ni paga: en M1 queda fuera; en votaciones, se abstiene. |
| El anfitrión pasa a segundo plano | Los invitados ven "Esperando al anfitrión…" y reintentan durante 2 min. El estado vive en la memoria del anfitrión: si vuelve, se sigue. |
| Se cierra la app del anfitrión | La mesa se pierde y los invitados vuelven a la home con "La mesa se ha cerrado". Persistir la mesa del anfitrión queda para la fase C3. Sin migración de anfitrión (demasiado complejo). |
| Alguien quiere entrar en mitad de una partida | `rechazo: en_partida`, salvo con un token válido. Puede entrar en la siguiente partida. |
| Mesa llena | Como mucho 10 asientos: `rechazo: llena`. |

### 3.6 Cómo encaja en `GameModule` sin reescribir los juegos
Hay una capa nueva en `lib/core/mesa/`. Los juegos actuales **no cambian** su modo de un móvil. Un juego se apunta al modo Mesa implementando unas reglas de mesa puras:

```
// lib/core/mesa/table_game.dart (Dart puro)
abstract class TableGame<S, A, V> {
  String get gameId; int get version;                 // gv
  S start(TableConfig c, List<Seat> seats, Random rng);
  S apply(S s, SeatId by, A action);                  // valida; lanza RejectedAction
  S onSeatGone(S s, SeatId seat);                     // "Seguir sin X"
  V viewFor(S s, SeatId seat);                        // proyección pública + privada
  // codecs JSON de A y V
}
abstract class TableTransport<A, V> {                 // lo que ve la UI
  SeatId get me; Stream<V> get views; Stream<Roster> get roster;
  Future<void> send(A action);
}
LocalTransport   // todos los asientos en un móvil (pasar el móvil); reglas en memoria
HostTransport    // reglas + servidor WebSocket; asiento propio por bucle en memoria
ClientTransport  // WebSocket; recibe vistas y envía acciones
```

- `GameModule` gana `TableGame? get tableGame => null;` y `Widget buildSeat(BuildContext, TableTransport)`. Con `null`, el juego no aparece en la Mesa.
- **El juego de cifras se escribe directamente con reglas de mesa**: su modo de un móvil usa `LocalTransport`. Esto prueba el patrón sin tocar los juegos antiguos.
- **El Infiltrado** reutiliza su motor puro (`InfiltradoDeal`, la votación, `InfiltradoOutcome`) envuelto en `InfiltradoTable`. Sus pantallas de un móvil no se tocan; las de asiento son nuevas en `lib/games/infiltrado/mesa/`.
- Rutas nuevas: `/mesa` (crear o unirse), `/mesa/sala` (sala de espera), `/mesa/juego/:id`. Una sola entrada en la home: "Cada uno con su móvil".
- Nada del modo Mesa escribe en `session.v1` (la Copa sigue oculta). Claves nuevas: `mesa.token.v1` y `mesa.nombre.v1` (último nombre usado). Los invitados no guardan nombres ajenos: al cerrar la sala solo queda su propio token durante 2 h.
- Interruptor `kMesaEnabled` (`lib/core/mesa/mesa_flag.dart`, `bool.fromEnvironment('MESA', defaultValue: false)`, con un provider inyectable en tests como `cupEnabledProvider`). Con el interruptor apagado no se ve la entrada en la home y `/mesa*` redirige a `/`.
- **Dart puro**: todo `lib/core/mesa/` salvo `ui/`, `mesa_controller.dart` y `mesa_flag.dart` importa solo `dart:*`, `package:cryptography` y archivos puros (nunca `package:flutter`). Lo vigila `test/mesa/pure_dart_test.dart` (B1.1). Así se prueba en este equipo con `dart test`.

### 3.7 Permisos y archivos de plataforma
- Android (`android/app/src/main/AndroidManifest.xml`): `android.permission.INTERNET`. Hoy no está en el manifiesto principal (sí en debug y profile). Se añade en B9, al publicar la Mesa, y entonces la ficha de Play enseña "acceso a la red". Sin `ACCESS_WIFI_STATE`, ubicación ni Bluetooth. Riesgo: si algún día se apunta a SDK 37 (Android 17), la red local pide `ACCESS_LOCAL_NETWORK` en tiempo de ejecución. Hoy `targetSdk = 36`.
- iOS (`ios/Runner/Info.plist`, solo en B10): `NSLocalNetworkUsageDescription` ("Para jugar con los móviles de tu mesa en la misma Wi-Fi. No se usa internet."). `NSBonjourServices = [_habinson._tcp]` solo con mDNS (C3). Sin cámara.
- **Estado B9 (2026-12-10): `INTERNET` ya está en el manifiesto principal** (con comentario). Texto en claro **PENDIENTE del spike B0.1, no aplicado**: no se ha añadido `usesCleartextTraffic` ni `networkSecurityConfig`. Razón: la política de texto en claro de Android (con `targetSdk` 36 el valor por defecto es "no permitido") la aplican las pilas HTTP del framework (HttpURLConnection, OkHttp, WebView), no los sockets nativos de `dart:io`, que es lo que usa la Mesa; por eso lo esperable es que `ws://` a una IP privada funcione sin nada más. Es una inferencia sin verificar en dispositivo ❓. Si en B0.1 (release, 2 Android) falla con "Cleartext HTTP traffic not permitted", lo mínimo es un `res/xml/network_security_config.xml` con `cleartextTrafficPermitted="false"` en la base y `true` solo para `10.0.0.0/8`, `172.16.0.0/12` y `192.168.0.0/16` (nota: `domain-config` no admite CIDR, solo dominios e IP literales, así que quizá haya que permitir texto en claro global o pasar a sockets TCP; decidirlo con el resultado del spike). No usar `android:usesCleartextTraffic="true"` global sin necesidad. Tampoco se declaran `ACCESS_NETWORK_STATE` ni `ACCESS_WIFI_STATE`: `NetworkInterface.list()` no los necesita; solo `ACCESS_NETWORK_STATE` si se enlaza el socket a la red Wi-Fi con canal nativo (riesgo §6).
- **Aviso de build:** con `INTERNET` en `main`, cualquier AAB 1.x (también con `MESA=false`) lo lleva y la ficha de Play enseñaría "acceso a la red". Para publicar la v1.1 antes que la Mesa (A5), construir desde una rama sin este cambio o revertirlo.
- A comprobar en el spike B0: si un `ws://` a una IP privada en release choca con la política de texto en claro (Android `usesCleartextTraffic`; ATS en iOS, con `NSAllowsLocalNetworking` previsto). Si choca, hay dos salidas: `network_security_config` con texto en claro permitido (la app no tiene más tráfico de red y el contenido ya va cifrado, §3.8) o sockets TCP sin WebSocket con tramas de longitud prefijada.

### 3.8 Cifrado del canal (`cs:1`, D31)
- **Saludo**: el invitado envía `hola` con su clave pública X25519 efímera y el anfitrión responde `clave` con la suya; las dos son nuevas en cada conexión. Ambos calculan el secreto compartido X25519 y derivan con HKDF-SHA256 (sal = las 3 letras del código en mayúsculas; info = `"habinson-mesa-cs1"`) 64 bytes: la clave invitado→anfitrión y la clave anfitrión→invitado (AES-256 cada una).
- **Mensajes**: AES-256-GCM. Nonce de 12 bytes = 4 bytes de dirección + contador de 64 bits que empieza en 0. Cada lado exige que el contador sea exactamente el siguiente: si se repite o se salta uno, cierra la conexión. La reconexión hace un saludo nuevo con claves nuevas y recupera el asiento con el `token` (cifrado).
- **Código equivocado**: el primer `presentar` no se descifra → `rechazo: codigo` en claro.
- **Qué protege**: los nombres y la partida frente a quien escucha la Wi-Fi (bares, hoteles). **Qué no**: un atacante activo en la misma Wi-Fi que se haga pasar por el anfitrión (no hay autenticación con un código de 3 letras). Se acepta en un juego de fiesta.
- **Paquete**: `cryptography` ^2.9.0 (Apache-2.0, dint.dev verificado; última versión hace unos 12 meses). Algoritmos usados: `X25519`, `Hkdf(hmac: Hmac.sha256())` y `AesGcm.with256bits()`, todos en Dart puro, así que se pueden probar con `dart test`. Si B2.2 descubre que alguno no tiene implementación pura, se para y vuelve al arquitecto. La alternativa es `pointycastle` (MIT), con ECDH P-256 en lugar de X25519.
- **Tiendas**: en Google Play se mantiene "No se recogen datos" por la excepción de cifrado de extremo a extremo (lo confirma B0.2). En Apple, ❓ exportación: con algoritmos estándar que no son del sistema, App Store Connect pide la declaración de cifrado francesa. Se decide en B10: usar `cryptography_flutter` (CryptoKit), presentar la declaración o no distribuir en Francia.

---

## 4. Qué juegos admiten el modo Mesa y modos nuevos

| Juego | Modo Mesa | Qué aporta | Prioridad |
|---|---|---|---|
| Juego de cifras (M1–M3, luego M4–M6) | Sí, desde el diseño | Respuestas secretas y revelado simultáneo; el farol con el valor solo en el móvil del Sabio | P1 |
| El Infiltrado | Sí | Rol y palabra en el móvil de cada uno, sin pasar el móvil; voto secreto simultáneo; la última oportunidad se teclea en el móvil propio | P1 |
| ¿Quién es más probable? | Sí (barato) | Voto secreto; la app cuenta y señala "al más señalado" (cambia el tono: anónimo) | P2 |
| ¿Qué preferirías? | Sí (barato) | Voto secreto y revelado de porcentajes ("4 contra 2") | P2 |
| Carrera de caballos | Sí | Apuestas privadas a la vez; la carrera se ve en todos los móviles, sincronizada por el anfitrión; cada uno ve su boleto | P2 |
| Yo nunca | Opcional | "Yo sí" anónimo: solo se revela cuántos | P3 |
| Trivia / Geografía | Opcional | Todos responden a la vez, con bonus por rapidez | P3 |
| Abecedario | No | Es de presentador y equipos; no gana nada | — |

Modos nuevos que solo tienen sentido con varios móviles. Las piezas de la Mesa se reutilizan entre ellos:

| Prioridad | Pieza o modo | Descripción |
|---|---|---|
| P1 | **Voto secreto simultáneo** (componente) | Lo usan el Infiltrado, M2, M3, ¿Quién es más probable? y ¿Qué preferirías?. Se construye una vez en `lib/core/mesa/ui/`. |
| P1 | **Respuesta oculta y revelado simultáneo** (componente) | M1, M4, M5 y "Al unísono". |
| P2 | **Carrera de cifras** (M5) | Apuesta privada sobre las respuestas de los demás. |
| P2 | **Al unísono** (juego nuevo) | Pregunta abierta ("Di una fruta roja"); se puntúa coincidir con la mayoría. Normalización de texto reutilizada del Infiltrado (D10). Contenido nuevo de unas 100 preguntas. Mecánica tipo "Herd Mentality", sin usar ese nombre. |
| P3 | **Reflejos** | "¡Ya!" sincronizado: el anfitrión fija la hora de salida con desfase medido por ping; cada móvil mide su reacción en local, así la latencia no influye. Sin contenido. A revisar por `habin:cumplimiento`: en Sorbos es una competición. |
| P3 | **El Infiltrado: lugares** | Cada móvil recibe un lugar y un papel; el infiltrado no sabe el lugar. Mecánica tipo Spyfall, sin usar ese nombre. |
| P3 | **Dibuja y adivina** | Trazos enviados por WebSocket; el resto adivina en su móvil. Es el más caro (lienzo y lista de palabras). |
| P3 | **Patata caliente entre móviles** | La bomba salta de un móvil a otro (ya estaba en la v1.1). |
| P3 | Mejoras de Mesa | mDNS (C3), asientos híbridos (varios jugadores en el móvil del anfitrión), mesa del anfitrión persistente, invitados por navegador (el anfitrión sirve una web y nadie tiene que instalar la app: gran palanca de crecimiento, pero duplica la UI). |

---

## 5. Fases

Esfuerzo relativo: 1 punto ≈ una subtarea de unas 30 acciones. Bloque A ≈ 16 pts; bloque B ≈ 28 pts (B0–B9) más B10; bloque C según lo que se elija.

### Bloque A · Juego de cifras en un móvil (v1.1, no depende de P1)

#### A1 · Esquema y piloto de contenido (2 pts)
- Cambia: `assets/content/es/cifras.json` (30 datos verificados con el esquema de 1.1) y el parser con su test.
- Hecho: `flutter test test/cifras_content_test.dart` en verde: ids únicos, campos obligatorios, `verificado` filtrado, `fecha_dato` ≤ `revisado`, regla `vivo` ≤ 10 %, categorías cerradas y lista negra.
- TDD: sí (parser y reglas del test). Agentes: `contenido-fiesta` (Opus medio) y `juego-flutter` (Sonnet alto).
- Subtareas (en paralelo):
  - **A1.1** Contenido piloto. agente: `contenido-fiesta` · toca: `assets/content/es/cifras.json` · depende de: — · en serie: no
  - **A1.2** Parser `CifraItem` y test de contenido. agente: `juego-flutter` · toca: `lib/games/cifras/cifras_data.dart`, `test/cifras_content_test.dart` · depende de: — (el esquema está fijado en este plan; el test se ejecuta sobre el JSON cuando A1.1 termine) · en serie: no
  - **A1.3** Verificación del piloto en otra sesión. agente: `contenido-fiesta` · toca: `assets/content/es/cifras.json` · depende de: A1.1 · en serie: sí (mismo JSON)

#### A2 · Motor puro y reglas de mesa de M1–M3 (3 pts)
- Cambia: el `TableGame` de cifras (estado, acciones, `apply`, `viewFor`, puntuación) y la distancia log/lineal. Todavía sin red: `lib/core/mesa/table_game.dart` y `local_transport.dart` solo con la interfaz y la implementación local.
- Hecho: tests de puntuación de cada mecánica (empates, clavado, mínimo de jugadores, referencia de M2 con `Random` sembrado, rotación del Sabio, "Seguir sin X") y `flutter analyze` limpio.
- TDD: sí. Agente: `juego-flutter` (Sonnet alto).
- Subtareas:
  - **A2.1** Interfaz `TableGame`/`TableTransport` y `LocalTransport`. agente: `juego-flutter` · toca: `lib/core/mesa/table_game.dart`, `lib/core/mesa/local_transport.dart`, `test/mesa/local_transport_test.dart` · depende de: — · en serie: no
  - **A2.2** Puntuación pura (distancia, clavado, deltas M1–M3). agente: `juego-flutter` · toca: `lib/games/cifras/domain/cifras_scoring.dart`, `test/cifras_scoring_test.dart` · depende de: — · en serie: no
  - **A2.3** `CifrasTable` (fases, acciones, vistas). agente: `juego-flutter` · toca: `lib/games/cifras/domain/cifras_table.dart`, `test/cifras_table_test.dart` · depende de: A2.1, A2.2 · en serie: no

#### A3 · Interfaz de un móvil y registro (3 pts)
- Cambia: módulo, pantallas (preparación, carta con "Dato de…", entrada numérica con escalas, revelado, resultado con `ConsequenceBanner`), paso de móvil y registro.
- Hecho: el juego aparece en la home en los 3 modos; M1–M3 jugables con cuadra y M1/M2 sin ella; tests de widget de humo y de desborde a letra 2.0 en 320x568; `no_emoji_test` en verde; prueba manual en el emulador.
- TDD: no. Agente: `juego-flutter` (Sonnet alto).
- Subtareas:
  - **A3.1** Entrada numérica con escalas y formato es-ES. agente: `juego-flutter` · toca: `lib/games/cifras/ui/cifras_number_input.dart`, `lib/games/cifras/cifras_format.dart`, `test/cifras_format_test.dart` · depende de: — · en serie: no
  - **A3.2** Pantallas de la ronda y del resultado. agente: `juego-flutter` · toca: `lib/games/cifras/ui/*` (salvo A3.1), `lib/games/cifras/cifras_module.dart` · depende de: A2.3, A3.1 · en serie: no
  - **A3.3** Textos, reglas y ayuda. agente: `habin:redactor-es` (Opus medio) · toca: `lib/games/cifras/cifras_texts.dart`, `docs/MICROCOPY.md`, `assets/content/es/ayuda.json` · depende de: P3 · en serie: sí (MICROCOPY y ayuda)
  - **A3.4** Registro, icono y ruta. agente: `habin:mecanico` (Haiku) · toca: `lib/games/registry.dart`, `lib/app/app_icons.dart` · depende de: A3.2 · en serie: sí (registro)

#### A4 · Contenido MVP y caducidad (3 pts)
- Cambia: hasta 120 datos verificados; `tools/cifras_caducidad.dart`; paso en el checklist; fuentes con atribución en los créditos.
- Hecho: test de contenido en verde con 120 o más verificados; el script lista la antigüedad y saca la muestra del 10 %; Javier revisa la muestra.
- TDD: no (contenido), salvo el script. Agentes: `contenido-fiesta` (escribir y verificar) e `implementador` (script).
- Subtareas:
  - **A4.1** Datos 31–75 (Geografía, Historia, Ciencia, Animales, Comida). agente: `contenido-fiesta` · toca: `assets/content/es/cifras.json` · depende de: A1.3 · en serie: sí
  - **A4.2** Datos 76–120 (Deporte, Dinero, Cuerpo humano, Cultura pop, Récords, Picante). agente: `contenido-fiesta` · toca: `assets/content/es/cifras.json` · depende de: A4.1 · en serie: sí
  - **A4.3** Verificación cruzada de A4.1 y A4.2 en otra sesión. agente: `contenido-fiesta` · toca: el mismo JSON · depende de: A4.2 · en serie: sí
  - **A4.4** Script de caducidad y muestra. agente: `habin:implementador` · toca: `tools/cifras_caducidad.dart`, `docs/store/CHECKLIST_GOOGLE_PLAY.md` · depende de: — · en serie: no (en paralelo con A4.1)
  - **A4.5** Créditos de fuentes. agente: `habin:mecanico` · toca: `assets/CREDITS.md`, `lib/app/credits_screen.dart` · depende de: A4.3 · en serie: no
  - **A4.6** Personas reales fuera de Sorbos (D30). TDD: sí. Campo opcional `"persona": true` en el esquema; el mazo lo filtra cuando el modo es Sorbos; test de que en Sorbos no sale ninguna; marcar cf_0006, cf_0024 y cf_0025 y las nuevas de A4.1/A4.2. agente: `juego-flutter` · toca: `lib/games/cifras/cifras_data.dart`, `lib/games/cifras/cifras_deck_provider.dart`, `test/cifras_content_test.dart`, `assets/content/es/cifras.json` · depende de: — (antes de A4.1 o después de A4.3, nunca a la vez: mismo JSON) · en serie: sí (JSON)

#### A5 · Revisión y publicación de la v1.1 (1 pt + tienda)
- Cambia: ficha y capturas, notas de la versión y `version` en `pubspec.yaml`.
- Hecho: `habin:revisor` LISTO; `flutter analyze` y `flutter test` en verde; AAB compilado con `--no-tree-shake-icons`; prueba cerrada.
- TDD: no. Agentes: `habin:revisor` (Sonnet alto), `habin:redactor-es` (ficha) y `habin:release-movil` (Sonnet medio; `pubspec.yaml` en serie).

#### A6 · M4 Horquilla (2 pts)
- Hecho: tests de los anchos y de los multiplicadores; no se ofrece en Retos (P4); UI de un móvil pasando el móvil.
- TDD: sí (motor). Agente: `juego-flutter`. Subtareas: **A6.1** puntuación y tabla (toca `cifras_scoring.dart`, `cifras_table.dart` y sus tests; depende de A5) · **A6.2** UI (toca `lib/games/cifras/ui/horquilla_*.dart`; depende de A6.1).

#### A7 · M6 Escalera (2 pts, opcional)
- Necesita al menos 20 `grupo` con 4 o más cartas cada uno (contenido) y la UI de arrastrar. TDD: sí (puntuación). Agentes: `contenido-fiesta` en paralelo con `juego-flutter`.

### Bloque B · Mesa con varios móviles (D29, D31)

Reglas comunes de B:
- **Verificación en este equipo**: `flutter test` está bloqueado aquí. El núcleo (Dart puro, §3.6) se prueba con `tools/dart_test_puro.ps1` (B1.1), que ejecuta `dart test` en una copia temporal. Los tests de widgets se ejecutan en el CI (`.github/workflows/test.yml`, B1.1). "Hecho" exige siempre `flutter analyze` limpio, más el arnés en verde (núcleo) o el CI en verde (UI).
- Todo queda tras `MESA=false` hasta B9: se puede fusionar en `main` sin cambiar la v1.x.
- Como mucho 2 agentes de código Flutter a la vez (`juego-flutter`, `habin:implementador`, `habin:mecanico`). `habin:cumplimiento` y `habin:redactor-es` no cuentan si no compilan.
- Tiempo de Javier: B0.1 (2 Android), B7.3 (3 Android) y B9.3 (prueba cerrada). Los avisos van como tareas de Todoist mediante `habin:secretario`.

#### B0 · Spike en dos Android y revisión de cumplimiento (2 pts + Javier)
- Cambia: rama `spike/mesa-local`, que **no se fusiona**: pantalla de prueba para crear una sala, unirse por IP y hacer eco cifrado. Informes en `docs/research/`.
- Hecho: matriz del spike rellenada (Android+Android en la misma Wi-Fi, en el punto de acceso del anfitrión y en una Wi-Fi sin internet). Comprobado en **release**: `ws://` a una IP privada (texto en claro), que `NetworkInterface.list()` da la IP de la Wi-Fi o del punto de acceso, pantalla bloqueada 30 s y reconexión, latencia, puerto ocupado y coste del saludo X25519 + AES-GCM en Dart puro en un móvil modesto (objetivo: menos de 300 ms). Veredicto de `habin:cumplimiento`.
- TDD: no. Agentes: `habin:implementador` (Sonnet medio) ∥ `habin:cumplimiento` (Opus medio).
- Truco sin dos móviles: dos emuladores con `adb -s <emu> forward tcp:47321 tcp:47321`; el invitado conecta a `10.0.2.2`.
- Subtareas:
  - **B0.1** Spike y matriz. agente: `habin:implementador` · toca: rama `spike/mesa-local` (`lib/spike/*`, manifiesto) y `docs/research/spike_mesa_local.md` en `main` · depende de: B2.1 (para el cifrado; si aún no está, se hace el eco en claro y se mide el cifrado aparte) · en serie: no
  - **B0.2** Cumplimiento de la Mesa: Data safety con cifrado propio de extremo a extremo; IARC y Apple UGC con solo nombres; `INTERNET` en el manifiesto; exportación de cifrado (Google/UE como producto de mercado masivo; Apple y la declaración francesa, ¿vale CryptoKit?); texto de privacidad. agente: `habin:cumplimiento` · toca: `docs/research/cumplimiento_mesa_b0.md` · depende de: — · en serie: no

#### B1 · Arnés de pruebas, protocolo y código de mesa (3 pts)
- Cambia: arnés `dart test` y CI; `protocol.dart` (sobre, tipos, codecs, validación) y `room_code.dart`.
- Hecho: el arnés ejecuta `test/mesa/local_transport_test.dart` en verde con `dart test`; el CI pasa `flutter analyze` y `flutter test`; fixtures congeladas de §3.4 que se siguen leyendo; tests de modo (`sorbos` o desconocido → `puntos`), de nombre (vacío, 17 caracteres, salto de línea, repetido) y de `p` desconocido; código de mesa: alfabeto de 23 letras, lectura tolerante (minúsculas, espacios, sin guion), IP completa en modo avanzado, octetos 0 y 255 rechazados.
- TDD: sí. Agente: `habin:implementador` (Sonnet alto en B1.2; medio en el resto).
- Subtareas:
  - **B1.1** Arnés y CI. Script que copia `lib/core/mesa/` (salvo `ui/`, `mesa_controller.dart`, `mesa_flag.dart`), `lib/core/consequences/consequences.dart`, `lib/games/cifras/cifras_data.dart`, `lib/games/cifras/domain/`, `lib/games/infiltrado/domain/` y `lib/games/infiltrado/mesa/` (si existe) y `test/mesa/**` a `%TEMP%` con un `pubspec.yaml` `name: habinson` (dependencias `test` y `cryptography`), cambia `package:flutter_test/flutter_test.dart` por `package:test/test.dart` y ejecuta `dart test`. Test `pure_dart_test.dart`: ningún archivo puro importa `package:flutter`. Workflow de GitHub en `ubuntu-latest`: `flutter analyze` + `flutter test` en cada push. agente: `habin:implementador` · toca: `tools/dart_test_puro.ps1`, `.github/workflows/test.yml`, `test/mesa/pure_dart_test.dart` · depende de: — · en serie: no
  - **B1.2** Protocolo v1 y fixtures. agente: `habin:implementador` · toca: `lib/core/mesa/protocol.dart`, `test/mesa/protocol_test.dart`, `test/mesa/fixtures/*.json` · depende de: B1.1 · en serie: no
  - **B1.3** Código de mesa. agente: `habin:implementador` · toca: `lib/core/mesa/room_code.dart`, `test/mesa/room_code_test.dart` · depende de: B1.1 · en serie: no

#### B2 · Canal cifrado (2 pts)
- Cambia: dependencias nuevas y `secure_channel.dart` (§3.8).
- Hecho: `flutter pub get` y `flutter analyze` limpios; licencias en `assets/CREDITS.md`; tests en el arnés: ida y vuelta en los dos sentidos; código equivocado → error de descifrado tipado; trama manipulada → rechazada; contador repetido o saltado → rechazado; claves distintas en cada conexión; vector fijo (claves privadas fijas en el test) guardado en `test/mesa/fixtures/cs1_vector.json`, que congela `cs:1`.
- TDD: sí. Agentes: `habin:mecanico` (Haiku) y `habin:implementador` (Sonnet alto).
- Subtareas:
  - **B2.1** Dependencias `cryptography: ^2.9.0` y `wakelock_plus: ^1.8.2`, con sus licencias (Apache-2.0, BSD-3) en los créditos. agente: `habin:mecanico` · toca: `pubspec.yaml`, `assets/CREDITS.md` · depende de: — · en serie: **sí** (`pubspec.yaml`)
  - **B2.2** `SecureChannel`: saludo, derivación y cifrado por tramas. Si X25519, HKDF o AES-GCM no corren en Dart puro con el arnés: BLOQUEADO y vuelta al arquitecto. agente: `habin:implementador` · toca: `lib/core/mesa/secure_channel.dart`, `test/mesa/secure_channel_test.dart`, `test/mesa/fixtures/cs1_vector.json` · depende de: B2.1, B1.1 · en serie: no

#### B3 · Anfitrión e invitado sin sockets (4 pts)
- Cambia: la lógica del anfitrión y del invitado sobre un canal abstracto de tramas, y un transporte en memoria que la conecta para tests y para la UI.
- Hecho (arnés): saludo `hola` → `clave` → `presentar` → `bienvenida`; rechazos `version`, `llena` (más de 10), `en_partida`, `codigo` y `espera` (5 códigos fallidos → 30 s); reconexión con token, que conserva el asiento; "Quitar de la mesa"; nombres repetidos con sufijo; reloj inyectable: 15 s sin respuesta → desconectado; `juegosComunes`; acción con `id` repetido descartada; **ningún frame hacia el asiento B lleva la parte privada de A** (test explícito); "Seguir sin X" → `onSeatGone`; `HostTransport` y `ClientTransport` implementan `TableTransport`; partida M1 de cifras completa con 1 anfitrión y 3 invitados en memoria, con cifrado; el modo `sorbos` del anfitrión llega a los invitados como `puntos`.
- TDD: sí. Agente: `habin:implementador` (Sonnet **alto**: base de todo B).
- Subtareas:
  - **B3.1** Sala del anfitrión: saludo, asientos, tokens, rechazos, quitar asiento y temporizadores. Se prueba con un `TableGame` de juguete. agente: `habin:implementador` · toca: `lib/core/mesa/host_core.dart`, `lib/core/mesa/frame_channel.dart`, `test/mesa/host_core_test.dart` · depende de: B1.2, B1.3, B2.2 · en serie: no
  - **B3.2** Partida, invitado y transporte en memoria. agente: `habin:implementador` · toca: `lib/core/mesa/host_session.dart`, `lib/core/mesa/client_core.dart`, `lib/core/mesa/memory_transport.dart`, `test/mesa/host_session_test.dart` · depende de: B3.1 · en serie: no

#### B4 · Sockets reales (2 pts)
- Cambia: `frame_channel` sobre WebSocket de `dart:io`, servidor con puertos de reserva y detección de la IP de la Wi-Fi o del punto de acceso.
- Hecho (arnés, sockets en `127.0.0.1`): anfitrión y 2 invitados juegan una partida del juego de juguete; puerto 47321 ocupado → 47322; el invitado cierra el socket y reconecta con su token; `pingInterval` de 5 s. Si B0.1 encontró problemas de texto en claro o de enrutado, se aplica aquí la salida de §3.7 (y se anota en `docs/decisions.md`).
- TDD: sí. Agente: `habin:implementador` (Sonnet alto).
- Subtareas:
  - **B4.1** Transporte WebSocket y red. agente: `habin:implementador` · toca: `lib/core/mesa/ws_host.dart`, `lib/core/mesa/ws_client.dart`, `lib/core/mesa/net_info.dart`, `test/mesa/ws_loopback_test.dart` · depende de: B3.2, B0.1 · en serie: no

#### B5 · Textos de la Mesa (1 pt)
- Cambia: todos los textos de la Mesa: entrada en la home ("Cada uno con su móvil"), crear y unirse, código, aviso de punto de acceso y de Wi-Fi con aislamiento, aviso de "en la Mesa se juega a Fichas o Retos", "Esperando a Ana…", "Seguir sin Ana", "Quitar de la mesa", "Actualiza la app", "La mesa se ha cerrado", código equivocado y pantalla previa que explica qué viaja ("solo tu nombre y la partida, cifrados, entre los móviles de la mesa").
- Hecho: `mesa_texts.dart` sin TODO; entrada en `docs/MICROCOPY.md`; sin "sorbo" ni emojis.
- TDD: no. Agente: `habin:redactor-es` (Opus medio).
- Subtareas:
  - **B5.1** agente: `habin:redactor-es` · toca: `lib/core/mesa/mesa_texts.dart`, `docs/MICROCOPY.md` · depende de: — · en serie: sí (`MICROCOPY.md`)

#### B6 · Pantallas de la Mesa (4 pts)
- Cambia: interruptor, controlador (Riverpod), pantallas de crear o unirse y de sala de espera, rutas y entrada en la home.
- Hecho: tests del controlador (estados: sin mesa, creando, sala, en partida, cerrada, error con motivo; token durante 2 h; pantalla encendida solo en el anfitrión con la sala abierta); con `MESA=false` no hay entrada y `/mesa*` redirige a `/` (test); tests de humo y de letra 2.0 en 320x568 (CI); `no_emoji_test` en verde; probado en dos emuladores con `adb forward`.
- TDD: sí (controlador); no (pantallas). Agente: `juego-flutter` (Sonnet alto).
- Subtareas:
  - **B6.1** (HECHO 2026-12-09: `mesa_flag.dart`, `mesa_state.dart`, `mesa_controller.dart`, `mesa_red_memoria.dart`; tests en `test/mesa/`) Interruptor y controlador. agente: `juego-flutter` · toca: `lib/core/mesa/mesa_flag.dart`, `lib/core/mesa/mesa_controller.dart`, `test/mesa/mesa_controller_test.dart` · depende de: B3.2 (usa el transporte en memoria; el de sockets se enchufa en B6.2) · en serie: no
  - **B6.2** (HECHO 2026-12-09: `lib/core/mesa/ui/*`, `mesa_red_ws.dart`, `test/mesa_screens_test.dart`, `test/mesa/mesa_red_ws_test.dart`; `mesaRedProvider` = sockets reales, reconexión de 2 min vía `WsClient.estado`, `mesa.enPartida`/`juego`) Pantallas de crear o unirse y de sala de espera. agente: `juego-flutter` · toca: `lib/core/mesa/ui/mesa_entry_screen.dart`, `lib/core/mesa/ui/mesa_join_screen.dart`, `lib/core/mesa/ui/mesa_lobby_screen.dart`, `test/mesa_screens_test.dart` · depende de: B6.1, B4.1, B5.1 (o marcadores `TODO-CONTENIDO`) · en serie: no
  - **B6.3** (HECHO 2026-12-09: `router.dart`, `home_screen.dart`, `game_module.dart`, `lib/app/mesa_game_screen.dart`, `mesaJuegosDe` en `mesa_juegos.dart`; `test/mesa_flag_test.dart`; cifras e Infiltrado siguen con `tableGame` null hasta B7.2 y B8.2) Rutas, home y `GameModule.tableGame`/`buildSeat` (null por defecto). agente: `juego-flutter` · toca: `lib/app/router.dart`, `lib/app/home_screen.dart`, `lib/games/game_module.dart`, `test/mesa_flag_test.dart` · depende de: B6.2 · en serie: **sí** (rutas)

#### B7 · El juego de cifras en la Mesa (3 pts + Javier)
- Cambia: componentes compartidos (voto secreto, respuesta oculta con revelado simultáneo, estado de los asientos con "Seguir sin X") y las vistas de asiento de M1–M3, que reutilizan `cifras_number_input.dart` y los widgets de la carta.
- Hecho: test de widget de una partida M1 con el transporte en memoria (CI); partida M1–M3 en 3 Android con desconexión y "Seguir sin X" (Javier); en Retos sale el reto y en Fichas los ±N; Sorbos no aparece.
- TDD: no (las reglas ya están probadas en A2 y B3). Agente: `juego-flutter`.
- Subtareas:
  - **B7.1** Componentes de la Mesa. agente: `juego-flutter` · toca: `lib/core/mesa/ui/secret_vote.dart`, `lib/core/mesa/ui/hidden_answer.dart`, `lib/core/mesa/ui/seat_status.dart` · depende de: B6.2 · en serie: no
  - **B7.2** (HECHO 2026-12-09: `lib/games/cifras/mesa/*`, `cifras_module.dart` con `tableGame`/`buildSeat`/`mesaAjustes`, `lib/core/mesa/ui/mesa_partida_marco.dart`, ajustes de sala en `mesa_juegos.dart` y `mesa_lobby_screen.dart`; `test/cifras_mesa_test.dart`; arreglo de ids repetidos en `HostTransport`, `test/mesa/host_transport_ids_test.dart`) Vistas de asiento de cifras. agente: `juego-flutter` · toca: `lib/games/cifras/mesa/*` y una línea en `lib/games/cifras/cifras_module.dart` · depende de: B6.3 · en serie: no
  - **B7.3** Integración, test y prueba en móviles. agente: `juego-flutter` · toca: `lib/games/cifras/mesa/*`, `test/cifras_mesa_test.dart` · depende de: B7.1, B7.2 · en serie: no

#### B8 · El Infiltrado en la Mesa (3 pts)
- Cambia: `InfiltradoTable` sobre el motor actual (`infiltrado_engine.dart`, sin tocarlo) y las vistas de asiento (rol, turno, voto, desempate y última oportunidad). Las pantallas de un móvil no cambian.
- Hecho: tests en el arnés: la palabra nunca llega a la vista del infiltrado; el voto es secreto hasta el recuento; desempate; abandono a mitad de la votación; **la palabra que teclea el infiltrado no aparece en ninguna vista ajena** (solo `acerto` y la palabra real); partida en 4 móviles (Javier).
- TDD: sí (tabla); no (vistas). Agente: `juego-flutter`.
- Subtareas:
  - **B8.1** `InfiltradoTable` y tests. agente: `juego-flutter` · toca: `lib/games/infiltrado/mesa/infiltrado_table.dart`, `test/mesa/infiltrado_table_test.dart` · depende de: — (solo `table_game.dart`, que ya existe; **puede empezar ya**) · en serie: no
  - **B8.2** (HECHO 2026-12-09: `lib/games/infiltrado/mesa/ui/*`, `infiltrado_mesa_texts.dart` (TODO-CONTENIDO), `infiltrado_module.dart` con `tableGame`/`buildSeat`/`mesaAjustes`; `test/infiltrado_mesa_test.dart`; palabras sin Atrevido en la Mesa) Vistas de asiento. agente: `juego-flutter` · toca: `lib/games/infiltrado/mesa/ui/*` y una línea en `lib/games/infiltrado/infiltrado_module.dart` · depende de: B8.1, B7.1, B6.3 · en serie: no

#### B9 · Cumplimiento y publicación en Android (2 pts + prueba cerrada)
- Cambia: `INTERNET` en el manifiesto principal; build de Android con `--dart-define=MESA=true` (iOS sigue sin él); política de privacidad ("en el modo Mesa, tu nombre y la partida viajan cifrados y directamente entre los móviles de tu mesa, por tu red local; nadie más los recibe y no se guardan al cerrar la sala"); ficha ("sin internet", ya no "sin conexión" ni "con un solo móvil"); Data safety, IARC y `CUESTIONARIOS_EDAD.md` según B0.2; `COMPLIANCE.md`; restricción del protocolo en `CLAUDE.md` (§7).
- Hecho: `habin:cumplimiento` y `habin:revisor` LISTO; cuestionarios revisados en pantalla; AAB con `--no-tree-shake-icons --dart-define=MESA=true`; prueba cerrada con 3 o más Android.
- TDD: no. Agentes: `habin:cumplimiento`, `habin:redactor-es` y `habin:release-movil` (Sonnet medio).
- Subtareas:
  - **B9.1** Cumplimiento y cuestionarios. agente: `habin:cumplimiento` · toca: `docs/COMPLIANCE.md`, `docs/store/cuestionarios.md`, `docs/store/CUESTIONARIOS_EDAD.md`, `docs/store/CHECKLIST_GOOGLE_PLAY.md` · depende de: B7.3, B0.2 · en serie: no
  - **B9.2** Política y ficha. agente: `habin:redactor-es` · toca: `docs/privacidad.html`, `docs/store/ficha_es.md` · depende de: B0.2 · en serie: no
  - **B9.3** Manifiesto, versión y build. agente: `habin:release-movil` · toca: `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml` (versión) · depende de: B9.1, B9.2 · en serie: **sí** (`pubspec.yaml`)

#### B10 · Mesa en iOS (2 pts + Codemagic e iPhone)
- Cambia: `NSLocalNetworkUsageDescription` en `Info.plist`; decisión de exportación de cifrado (CryptoKit con `cryptography_flutter`, declaración francesa o sin Francia) y `ITSAppUsesNonExemptEncryption`; `MESA=true` en `codemagic.yaml`; ficha y notas de iOS.
- Hecho: diálogo de red local, segundo plano y reconexión probados en un iPhone real; mesa mixta Android + iOS; decisión registrada en `docs/decisions.md`.
- TDD: no. Agentes: `habin:cumplimiento` (exportación) y después `habin:release-movil`.

### Bloque C · Ampliaciones (por prioridad, una fase cada una)
- C0 Carrera de cifras M5 en la Mesa (2 pts; TDD sí en los pagos; solo Fichas) · C1 Voto secreto en ¿Quién es más probable? y ¿Qué preferirías? (2 pts) · C2 Carrera de caballos con apuestas privadas (4 pts; solo Fichas en la Mesa) · C3 descubrimiento mDNS con `bonsoir` y mesa persistente del anfitrión (3 pts) · C4 Al unísono (3 pts + contenido; ojo: es texto libre entre móviles, requiere una decisión nueva sobre D31) · C5 Reflejos (2 pts) · C6 Dibuja y adivina (5 pts; también texto o dibujo libre: decisión nueva) · C7 invitados por navegador (8 pts; decisión aparte).

### Paralelismo recomendado
- Bloque A: A1.1 ∥ A1.2 · A2.1 ∥ A2.2 · A3.1 ∥ A3.3 · A4.4 ∥ A4.1.
- Bloque B por olas (como mucho 2 agentes de código; cumplimiento y redacción van aparte):

| Ola | Código (máx. 2) | Sin compilar | Condición |
|---|---|---|---|
| 1 | B1.1 ∥ B8.1 | B0.2 ∥ B5.1 | — |
| 2 | B2.1 (corta), después B1.2 ∥ B1.3 | — | B1.1 hecho |
| 3 | B2.2 ∥ B0.1 (rama spike) | — | B2.1 hecho; Javier con 2 Android para B0.1 |
| 4 | B3.1 (solo, Sonnet alto) | — | B1.2, B1.3, B2.2 |
| 5 | B3.2 | — | B3.1 |
| 6 | B4.1 ∥ B6.1 | — | B3.2; B0.1 para B4.1 |
| 7 | B6.2, después B6.3 | — | B4.1, B5.1 |
| 8 | B7.1 ∥ B7.2, después B7.3 ∥ B8.2 | — | B6.3 |
| 9 | B9.3 | B9.1 ∥ B9.2 | B7.3 (B8.2 opcional para publicar) |

- Archivos compartidos que obligan a ir en serie: `pubspec.yaml` (B2.1, B9.3), `docs/MICROCOPY.md` (B5.1 y cualquier A3.3 pendiente), rutas (B6.3) y `assets/content/es/cifras.json` (A4.x).

---

## 6. Riesgos

| Riesgo | Impacto | Mitigación |
|---|---|---|
| Datos que caducan o están mal | Pérdida de confianza y reseñas malas | Fecha visible, preguntas con periodo cerrado, `revisado` en el test, script antes de cada versión, doble verificación y muestra de Javier. |
| Wi-Fi con aislamiento de clientes | La Mesa no conecta | Mensaje claro y punto de acceso del anfitrión; probado en B0. |
| iOS suspende los sockets en segundo plano | Desconexiones constantes | Instantáneas completas, reconexión con token, pantalla encendida en el anfitrión y "Seguir sin X". |
| Android en una Wi-Fi sin internet manda el tráfico por datos móviles | El invitado no llega al anfitrión | Se comprueba en B0; si pasa, enlazar el socket a la red Wi-Fi con un canal nativo pequeño. |
| Seguridad de datos de Play y privacidad de Apple | Rechazo o ficha engañosa | Canal cifrado (§3.8) y revisión de `habin:cumplimiento` en B0.2 y B9.1. Plan B: declarar "Nombre" efímero. |
| Exportación de cifrado en iOS (declaración francesa) | Retrasa B10 | iOS va después y con la Mesa apagada; en B10 se decide entre CryptoKit, la declaración o no distribuir en Francia. |
| Atacante activo en la misma Wi-Fi (se hace pasar por el anfitrión) | Lee nombres de una mesa | Asumido (juego de fiesta, código corto). Se documenta en la política sin prometer más de lo que hay. |
| `cryptography` con poco ritmo de versiones (la última, hace unos 12 meses) | Se rompe con una versión futura de Dart | Dart puro y solo tres algoritmos estándar. La alternativa es `pointycastle` (MIT), con ECDH P-256 y `cs:2`. |
| Versiones mezcladas en una misma mesa | Errores raros | `hola`/`clave`/`rechazo` congelados, `juegosComunes` y "Actualiza la app". |
| `flutter test` bloqueado en el PC de Javier (Code Integrity) | Sin verificación local | Núcleo en Dart puro con el arnés `dart test` (B1.1) y CI de GitHub para los widgets. |
| Probar exige 2 o más móviles físicos | Fases B lentas | Truco de `adb forward`, transporte en memoria y test con sockets en `127.0.0.1`. |

---

## 7. Cambios en `CLAUDE.md` y en los agentes (P1 ya decidida en D29)
El arquitecto solo escribe en `docs/`: estos cambios los aplica la sesión principal o Javier.
- `CLAUDE.md`: la primera restricción ya recoge D29. Hay que añadir, al publicar B9, esta restricción:
  > Mesa (D31): canal cifrado `cs:1`, solo Fichas y Retos (nunca Sorbos) y sin texto libre entre móviles salvo el nombre. El saludo en claro (`hola`/`clave`/`rechazo`), `p:1`, `cs:1` y el formato del código de mesa no cambian tras publicar; cualquier cambio va con `p:2`/`cs:2`. La Mesa va tras `--dart-define=MESA` (apagada por defecto).
- `.claude/agents/juego-flutter.md` (contradicción con D29), cambios de texto exactos:
  - Línea 13: `(Flutter + go_router, 100 % offline, sin red, analítica ni anuncios)` → `(Flutter + go_router; sin internet, servidores, analítica, anuncios ni cuentas; ver D29 y D31)`.
  - Línea 20, sustituir la línea entera por:
    > - Persistencia solo local (`lib/core/storage.dart`). Ningún dato sale del dispositivo, salvo en el modo Mesa (`lib/core/mesa/`, D29 y D31): solo viaja entre los móviles de la mesa, por red local, cifrado y sin servidor ni relay; sin Sorbos ni texto libre salvo el nombre, y sin guardar datos de otros jugadores al cerrar la sala.
  - Línea 18 (de paso): `ningún texto de juego menciona alcohol directamente` sigue valiendo. Línea 19 (`La puntuación entre juegos va a la Copa`): añadir `(oculta, D26)`.

## Lo que no se puede deshacer
- Los ids `cf_NNNN` del contenido (no se reutilizan).
- El protocolo `mesa` v1 una vez publicado: `hola`/`clave`/`rechazo` en claro, `p:1`, la suite `cs:1` (X25519 + HKDF-SHA256 + AES-256-GCM, vector congelado en `test/mesa/fixtures/cs1_vector.json`) y el formato del código de mesa (`KTR-37`).
- Las claves de preferencias nuevas (`mesa.token.v1`, `mesa.nombre.v1` y las de preparación de cifras): solo cambian con `.v2`.
- El campo `persona` del esquema de cifras, una vez publicado (se puede añadir otro, no cambiar su sentido).
- `INTERNET` en el manifiesto de Play: quitarlo más adelante es posible, pero la ficha y Data safety ya habrán cambiado.
- `session.v1` no se toca en ninguna fase.
