# Habinson

Recopilatorio de juegos de fiesta en Flutter, solo en español. Las reglas comunes de Javier y el equipo de agentes (`habin:*`) llegan por el plugin `habin`; aquí solo lo propio de Habinson.

## Restricciones duras
- Sin analítica, anuncios ni cuentas, y sin internet para jugar. La v1 es 100 % offline. **La v2 (D29) añade partidas multidispositivo solo entre los móviles de la mesa** (red local, hotspot, Nearby/Bluetooth): los datos de una partida solo viajan entre esos móviles y no se guardan fuera de ellos. Un servidor propio o relay en internet NO está permitido hasta que Javier lo decida y quede en `docs/decisions.md`. Copia de seguridad de Android desactivada a propósito.
- Modo multidispositivo: nunca obligatorio. Todo juego sigue funcionando en un solo móvil (pass-and-play). Los permisos (Bluetooth, red local, cámara para QR) se piden solo al abrir una sala, con su texto de uso.
- Mesa (D31): canal cifrado `cs:1`, solo Puntos por ahora (Tragos en la Mesa queda pospuesto, D35, y exigiría `cs:2` y +18 en cada móvil) y sin texto libre entre móviles salvo el nombre. El saludo en claro (`hola`/`clave`/`rechazo`), `p:1`, `cs:1` y el formato del código de mesa no cambian tras publicar; cualquier cambio va con `p:2`/`cs:2`. La Mesa va tras `--dart-define=MESA` (apagada por defecto). Antes de publicarla, política, ficha, Data safety e IARC se cambian a la vez (`docs/COMPLIANCE.md` #16).
- Datos reales (estadísticas, poblaciones): solo con licencia verificada y **fecha de corte visible** en la carta; nunca cifras inventadas ni "de memoria" (`assets/CREDITS.md` lleva la fuente).
- Modo **Tragos** (D35): es el modo por defecto, pero solo con `adultConfirmed` (+18); **Puntos** es el modo neutro sin alcohol. Sin +18 o en Puntos no se ve ningún texto de tragos, beber ni agua. Un trago es un sorbo, "el doble" sin tope (plan B: tope en `resolveLoss`) y alternativa de agua siempre visible, con moderación. No hay modo Retos. Ni la ficha ni las capturas muestran el chupito ni "el doble".
- Cada juego implementa `GameModule` en `lib/games/<juego>/` y se registra en `lib/games/registry.dart`.
- Sin emojis ni `Icons` de Material en la UI: iconos con `AppIcon` (lo vigila `no_emoji_test`).
- Contenido propio o con licencia verificada; lo no verificado se marca en `assets/CREDITS.md`, no se inventa. Nada de "Rosco"/"Pasapalabra".
- ID de app `es.jlopez0.habinson`: no se cambia tras publicar. El formato `session.v1` solo cambia con una clave `.v2` y migración.
- Android: compilar con `--no-tree-shake-icons` (Device Guard bloquea `font-subset.exe`).

## Dónde mirar
- Estado y plan: `docs/PLAN_PUBLICACION.md` (con la bitácora del jefe); decisiones en `docs/decisions.md`.
- Cumplimiento y tiendas: `docs/COMPLIANCE.md`, `docs/store/`. Diseño: `docs/DISENO_ALMA.md`, `docs/MICROCOPY.md`.
- Agentes propios: `juego-flutter` (código de juegos) y `contenido-fiesta` (contenido).

## Antes de dar algo por hecho
`flutter analyze` limpio y `flutter test` en verde. Cambios de datos, firma o publicación → `habin:revisor`.
