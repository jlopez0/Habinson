/// Todos los textos visibles de la Mesa (un móvil por jugador, D29 y D31).
/// Dart puro, sin Flutter: lo vigila `test/mesa/pure_dart_test.dart`.
///
/// Criterio:
/// - "la Mesa" (con mayúscula) es el modo; "la mesa" es una partida concreta
///   con su código ("Abrir mesa", "Quitar de la mesa").
/// - Sin género: "quien abre la mesa" en lugar de "el anfitrión"; "Sin
///   conexión" en lugar de "desconectado".
/// - En la Mesa solo hay Fichas y Retos (D31). Aquí no se nombra el tercer
///   modo: si estaba activo, la mesa abre en Fichas con [avisoSoloFichasRetos].
/// - Vocabulario por modo (D19): "suma" y "paga" solo en Fichas; en Retos,
///   "le toca".
/// - Lo que se dice de privacidad coincide con §3 de
///   `docs/PLAN_MULTIDISPOSITIVO.md` y con la política (B9.2).
abstract final class MesaTexts {
  // --- Entrada en la home -------------------------------------------------

  static const entradaTitulo = 'Cada uno con su móvil';
  static const entradaSubtitulo = 'Una mesa, varios móviles, sin internet';

  // --- Pantalla previa: cómo funciona y qué viaja --------------------------

  static const previaTitulo = 'Cómo funciona la Mesa';

  /// Puntos de la pantalla previa, en orden.
  static const previaPuntos = <String>[
    'Alguien abre la mesa y los demás se unen con su código. Cada uno juega desde su móvil.',
    'No usa internet. Los móviles se hablan por la misma Wi-Fi o por el punto de acceso de quien abre la mesa.',
    'Solo viajan tu nombre y la partida, cifrados, entre los móviles de la mesa. Nadie más los recibe y no se guardan al cerrarla.',
    avisoSoloFichasRetos,
  ];

  static const noUsaInternet =
      'No usa internet: todo va de móvil a móvil por la red de la mesa.';
  static const avisoSoloFichasRetos = 'En la Mesa se juega a Fichas o Retos.';

  static const abrirMesa = 'Abrir mesa';
  static const unirmeConCodigo = 'Unirme con código';

  // --- Tu nombre ----------------------------------------------------------

  static const tuNombre = 'Tu nombre';
  static const tuNombreAyuda = 'Así te verán en la mesa.';
  static const escribeUnNombre = 'Escribe un nombre';

  static String nombreDemasiadoLargo(int max) => 'Como mucho $max caracteres';

  // --- Abrir mesa (quien la abre) -----------------------------------------

  static const abriendoMesa = 'Abriendo la mesa…';
  static const codigoTitulo = 'Código de la mesa';
  static const codigoInstruccion =
      'Que cada uno lo escriba en su móvil, en «Unirme con código».';
  static const mismaRed =
      'Todos en la misma Wi-Fi o en el punto de acceso de este móvil.';
  static const noSalgasDeLaApp =
      'No salgas de la app en este móvil: si sales, los demás se quedan esperando.';
  static const consejoPuntoDeAcceso =
      'Sin Wi-Fi también se juega: activa el punto de acceso de este móvil y que los demás se conecten a él. No hacen falta datos.';
  static const consejoWifiPublica =
      'Algunas Wi-Fi de bares y hoteles no dejan que los móviles se vean. Si nadie consigue entrar, usa el punto de acceso de este móvil.';

  /// Aviso al abrir la mesa con un modo que no existe en la Mesa (D31).
  static const avisoMesaEnFichas =
      'En la Mesa se juega a Fichas o Retos. Esta mesa empieza en Fichas.';

  /// Para la opción avanzada de los invitados.
  static String ipDeEstaMesa(String ip) => 'IP de esta mesa: $ip';

  /// Lectura para lectores de pantalla: `KTR-37` → "K, T, R, 37".
  static String codigoLeido(String codigo) {
    final limpio = codigo.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final letras = limpio.replaceAll(RegExp(r'[0-9]'), '').split('');
    final numero = limpio.replaceAll(RegExp(r'[A-Z]'), '');
    return [...letras, if (numero.isNotEmpty) numero].join(', ');
  }

  // --- Unirse (invitado) --------------------------------------------------

  static const unirmeTitulo = 'Unirme con código';
  static const codigoCampo = 'Código de la mesa';
  static const codigoEjemplo = 'KTR-37';
  static const codigoAyuda = 'Te lo da quien ha abierto la mesa.';
  static const codigoFormato =
      'El código son 3 letras y un número, como KTR-37.';
  static const entrar = 'Entrar';
  static const buscandoMesa = 'Buscando la mesa…';

  static const escribirIp = 'Escribir la IP';
  static const ipCampo = 'IP de la mesa';
  static const ipAyuda =
      'Solo si el código no funciona. Sale en el móvil de quien abre la mesa.';
  static const ipNoValida = 'Esa IP no es válida';

  // --- Sala de espera -----------------------------------------------------

  static const salaTitulo = 'La mesa';
  static const esperandoGente = 'Esperando a que se sienten los demás…';
  static const tu = 'Tú';
  static const etiquetaAbreLaMesa = 'Abre la mesa';
  static const sinConexion = 'Sin conexión';
  static const reconectando = 'Reconectando…';

  static String sentados(int n) => '$n en la mesa';

  static String caben(int max) => 'Caben $max como mucho.';

  static String hacenFalta(int n) => 'Hacen falta al menos $n en la mesa.';

  static String teHasSentado(String nombre) => 'Te has sentado como $nombre.';

  static String seHaSentado(String nombre) => '$nombre se ha sentado';

  static String haPerdidoLaConexion(String nombre) =>
      '$nombre ha perdido la conexión';

  static String haVuelto(String nombre) => '$nombre ha vuelto';

  /// Lo que ve un invitado en la sala mientras no empieza nada.
  static String esperandoQueEmpiece(String quienAbre) =>
      'Cuando estéis todos, $quienAbre elige juego y empieza.';

  static const modoTitulo = 'Se juega a';

  /// Nombre del modo en la Mesa: solo hay dos (D31).
  static String modoNombre({required bool retos}) => retos ? 'Retos' : 'Fichas';

  static const eligeJuego = 'Elige juego';
  static const sinJuegosComunes =
      'No hay ningún juego que tengáis todos. Actualizad la app.';
  static const empezar = 'Empezar';

  /// Marcador: un juego declara `tableGame` pero aún no tiene pantalla de asiento.
  static const juegoSinAsiento = 'Este juego aún no se puede jugar en la Mesa.';

  // --- Quitar de la mesa --------------------------------------------------

  static const quitarDeLaMesa = 'Quitar de la mesa';

  static String quitarTitulo(String nombre) => '¿Quitar a $nombre de la mesa?';

  static const quitarCuerpo = 'Su móvil sale de la mesa y deja de ver la partida.';
  static const quitar = 'Quitar';

  static String yaNoEsta(String nombre) => '$nombre ya no está en la mesa';

  static const teHanQuitadoTitulo = 'Te han quitado de la mesa';
  static const teHanQuitadoCuerpo = 'Quien la abrió te ha sacado de la partida.';

  // --- Durante la partida -------------------------------------------------

  /// "Esperando a Ana…", "Esperando a Ana y Luis…".
  static String esperandoA(List<String> nombres) =>
      'Esperando a ${listaNombres(nombres)}…';

  static const hechoEsperando = 'Hecho. Esperando a los demás…';

  static String seguirSin(String nombre) => 'Seguir sin $nombre';

  /// Botón aún inactivo: "Seguir sin Ana (12)".
  static String seguirSinCuenta(String nombre, int segundos) =>
      'Seguir sin $nombre ($segundos)';

  /// Qué pasa con quien se queda fuera de la ronda.
  static String seguirSinAyuda(String nombre, {required bool retos}) => retos
      ? 'Esta ronda, a $nombre no le toca nada.'
      : 'Esta ronda, $nombre no suma ni paga.';

  static String seguirSinVoto(String nombre) =>
      'Esta votación sigue sin el voto de $nombre.';

  /// Invitado: quien abrió la mesa ha salido de la app.
  static String esperandoAQuienAbre(String nombre) =>
      'Esperando a $nombre, que abrió la mesa…';

  static const vuelveALaApp =
      'Si vuelve a la app, la partida sigue donde estaba.';

  // --- Salir y cerrar -----------------------------------------------------

  static const salirDeLaMesa = 'Salir de la mesa';
  static const salirTitulo = '¿Salir de la mesa?';
  static const salirCuerpo =
      'Puedes volver con el mismo código mientras siga abierta.';
  static const salir = 'Salir';
  static const seguir = 'Seguir';

  static const cerrarMesa = 'Cerrar mesa';
  static const cerrarTitulo = '¿Cerrar la mesa?';
  static const cerrarCuerpo = 'Se acaba la partida para todos.';

  static const mesaCerradaTitulo = 'La mesa se ha cerrado';
  static const mesaCerradaCuerpo =
      'La partida se queda aquí. Para seguir, abrid otra mesa.';

  // --- Errores ------------------------------------------------------------

  static const reintentar = 'Reintentar';
  static const volver = 'Volver';

  static const noSeEncuentraTitulo = 'No se encuentra la mesa';
  static const noSeEncuentraCuerpo =
      'Revisa el número del código y que estéis en la misma Wi-Fi o en el punto de acceso de quien la abre.';

  static const codigoEquivocadoTitulo = 'Código equivocado';
  static const codigoEquivocadoCuerpo =
      'La mesa existe, pero las letras no coinciden. Revísalas y vuelve a probar.';

  static const demasiadosIntentosTitulo = 'Demasiados intentos';

  static String demasiadosIntentosCuerpo(int segundos) =>
      'Espera $segundos segundos y vuelve a probar.';

  static const mesaLlenaTitulo = 'La mesa está llena';

  static String mesaLlenaCuerpo(int max) =>
      'Caben $max como mucho. Si alguien se levanta, hay sitio.';

  static const enPartidaTitulo = 'La partida ya ha empezado';
  static const enPartidaCuerpo = 'Podrás sentarte cuando acabe esta.';

  static const actualizaTitulo = 'Actualiza la app';
  static const actualizaCuerpo =
      'Este móvil y el de la mesa tienen versiones distintas. Actualizad la app en los dos.';

  static const sinWifiTitulo = 'Este móvil no está en ninguna Wi-Fi';
  static const sinWifiInvitado =
      'Conéctate a la Wi-Fi de la mesa o al punto de acceso de quien la abre.';
  static const sinWifiAnfitrion =
      'Para abrir una mesa, conecta este móvil a una Wi-Fi o activa su punto de acceso.';

  static const noSePudoAbrirTitulo = 'No se pudo abrir la mesa';
  static const noSePudoAbrirCuerpo = 'Vuelve a probar en unos segundos.';

  static const conexionPerdida = 'Se ha perdido la conexión. Reconectando…';

  static const permisoRedLocalTitulo = 'Falta el permiso de red local';
  static const permisoRedLocalCuerpo =
      'Sin él, los móviles de la mesa no se ven. Actívalo en Ajustes, Habinson, Red local.';

  /// Texto de uso del permiso de red local de iOS (`Info.plist`, fase B10).
  static const permisoRedLocalUso =
      'Para jugar con los móviles de tu mesa en la misma Wi-Fi. No se usa internet.';

  // --- Utilidades ---------------------------------------------------------

  /// "Ana", "Ana y Luis", "Ana, Luis y Eva".
  static String listaNombres(List<String> nombres) => nombres.length <= 1
      ? nombres.join()
      : '${nombres.sublist(0, nombres.length - 1).join(', ')} y ${nombres.last}';
}
