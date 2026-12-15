// Estado y logica pura del controlador de la Mesa (plan B6.1, D31). Dart puro:
// solo `dart:*` y archivos puros. El controlador (Riverpod) esta en
// `mesa_controller.dart`.
import 'dart:convert';

import '../consequences/consequences.dart';
import 'client_core.dart';
import 'host_session.dart';
import 'protocol.dart';
import 'room_code.dart';

/// Cuanto vale el token de reconexion de un invitado (plan §3.5).
const Duration kMesaTokenTtl = Duration(hours: 2);

/// Claves de `SharedPreferences` de la Mesa (plan §3.6). Nada mas se guarda.
const String kMesaTokenKey = 'mesa.token.v1';
const String kMesaNombreKey = 'mesa.nombre.v1';

// --- Modo ----------------------------------------------------------------------

/// En la Mesa solo hay Puntos por ahora (D31; Tragos llega en la fase 4): Tragos se
/// trata como Puntos. `MesaModo.retos` sigue existiendo solo para leer el cable.
MesaModo modoDeMesa(ConsequenceMode m) => MesaModo.puntos;

/// `true` si [m] no existe en la Mesa y la mesa abre en Puntos (hay que avisar
/// con `MesaTexts.avisoMesaEnPuntos`).
bool mesaAvisaPuntos(ConsequenceMode m) => m == ConsequenceMode.tragos;

// --- Token ---------------------------------------------------------------------

/// Lo unico que un invitado guarda de una mesa: el token, el codigo (para saber
/// de que mesa es) y cuando caduca. Ningun nombre ni dato de otros jugadores.
class MesaTokenGuardado {
  const MesaTokenGuardado({
    required this.token,
    required this.codigo,
    required this.expiraEn,
  });

  factory MesaTokenGuardado.nuevo({
    required String token,
    required String codigo,
    required DateTime ahora,
  }) =>
      MesaTokenGuardado(
        token: token,
        codigo: codigo,
        expiraEn: ahora.add(kMesaTokenTtl),
      );

  final String token;

  /// Codigo canonico (`KTR-37`).
  final String codigo;
  final DateTime expiraEn;

  bool vigente(DateTime ahora) => ahora.isBefore(expiraEn);

  String encode() => jsonEncode({
        'token': token,
        'codigo': codigo,
        'expira': expiraEn.toUtc().millisecondsSinceEpoch,
      });

  /// Lee lo guardado; devuelve null si falta o esta danado.
  static MesaTokenGuardado? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      final token = j['token'];
      final codigo = j['codigo'];
      final expira = j['expira'];
      if (token is! String || codigo is! String || expira is! int) return null;
      return MesaTokenGuardado(
        token: token,
        codigo: codigo,
        expiraEn: DateTime.fromMillisecondsSinceEpoch(expira, isUtc: true),
      );
    } on FormatException {
      return null;
    }
  }
}

// --- Motivos -------------------------------------------------------------------

enum MesaErrorMotivo {
  sinWifi,
  permisoRedLocal,
  noSePudoAbrir,
  codigoNoValido,
  noSeEncuentra,
  codigoEquivocado,
  demasiadosIntentos,
  mesaLlena,
  enPartida,
  version,
  otro,
}

/// Traduce el motivo de una `ConexionRechazada` (rechazo o `fin` antes de la
/// bienvenida).
MesaErrorMotivo motivoDeRechazo(String wire) => switch (wire) {
      'version' => MesaErrorMotivo.version,
      'llena' => MesaErrorMotivo.mesaLlena,
      'en_partida' => MesaErrorMotivo.enPartida,
      'codigo' => MesaErrorMotivo.codigoEquivocado,
      'espera' => MesaErrorMotivo.demasiadosIntentos,
      'sin_conexion' => MesaErrorMotivo.noSeEncuentra,
      _ => MesaErrorMotivo.otro,
    };

/// Por que un invitado se queda sin mesa.
enum MesaCierre {
  /// "Quitar de la mesa".
  quitado,

  /// Quien la abrio la cerro (o cualquier otro `fin`).
  mesaCerrada,

  /// Se corto la conexion (o fallo el protocolo): se puede reconectar.
  conexionPerdida;

  static MesaCierre deMotivo(String motivo) => switch (motivo) {
        'quitado' => quitado,
        'conexion_perdida' || 'protocolo' => conexionPerdida,
        _ => mesaCerrada,
      };
}

/// La red no pudo abrir la mesa o llegar a ella. Lo lanza una [MesaRed].
class MesaRedError implements Exception {
  const MesaRedError(this.motivo);

  final MesaErrorMotivo motivo;

  @override
  String toString() => 'MesaRedError: ${motivo.name}';
}

// --- Estados -------------------------------------------------------------------

enum MesaRol { anfitrion, invitado }

sealed class MesaState {
  const MesaState();
}

/// No hay mesa.
class MesaSinMesa extends MesaState {
  const MesaSinMesa();
}

/// Se esta abriendo la mesa (anfitrion) o entrando en ella (invitado).
class MesaCreando extends MesaState {
  const MesaCreando(this.rol);

  final MesaRol rol;
}

/// Sentados en la sala, sin partida.
class MesaSala extends MesaState {
  const MesaSala({
    required this.rol,
    required this.codigo,
    required this.info,
    this.avisoEnPuntos = false,
    this.direccion,
    this.reconectando = false,
  });

  final MesaRol rol;

  /// Codigo canonico (`KTR-37`).
  final String codigo;
  final MesaInfo info;

  /// La mesa se abrio con Tragos activo y empieza en Puntos (D31).
  final bool avisoEnPuntos;

  /// IP de la mesa (solo quien la abre): por si el codigo no basta.
  final String? direccion;

  /// Invitado: se cortó la conexion y se reintenta sola.
  final bool reconectando;

  MesaSala conInfo(MesaInfo i) => MesaSala(
        rol: rol,
        codigo: codigo,
        info: i,
        avisoEnPuntos: avisoEnPuntos,
        direccion: direccion,
        reconectando: reconectando,
      );

  MesaSala conReconectando(bool r) => MesaSala(
        rol: rol,
        codigo: codigo,
        info: info,
        avisoEnPuntos: avisoEnPuntos,
        direccion: direccion,
        reconectando: r,
      );
}

/// Hay una partida en marcha.
class MesaEnPartida extends MesaState {
  const MesaEnPartida({
    required this.rol,
    required this.codigo,
    required this.info,
    required this.juego,
    this.reconectando = false,
  });

  final MesaRol rol;
  final String codigo;
  final MesaInfo info;

  /// Id del juego (`GameModule.id`).
  final String juego;

  /// Invitado: se cortó la conexion y se reintenta sola.
  final bool reconectando;

  MesaEnPartida conInfo(MesaInfo i) => MesaEnPartida(
        rol: rol,
        codigo: codigo,
        info: i,
        juego: juego,
        reconectando: reconectando,
      );

  MesaEnPartida conReconectando(bool r) => MesaEnPartida(
        rol: rol,
        codigo: codigo,
        info: info,
        juego: juego,
        reconectando: r,
      );
}

/// El invitado se ha quedado sin mesa (la han cerrado, le han quitado o se
/// cortó la conexion).
class MesaCerrada extends MesaState {
  const MesaCerrada(this.cierre);

  final MesaCierre cierre;
}

/// No se pudo abrir la mesa o entrar en ella.
class MesaError extends MesaState {
  const MesaError(this.motivo, {this.detalle});

  final MesaErrorMotivo motivo;

  /// Texto tecnico (para depurar, no para mostrar).
  final String? detalle;
}

// --- Dependencias de plataforma (inyectables) ----------------------------------

/// Claves y valores de texto en el dispositivo (`SharedPreferences` en la app).
abstract interface class MesaAlmacen {
  String? leer(String clave);
  Future<void> escribir(String clave, String valor);
  Future<void> borrar(String clave);
}

/// Mantiene la pantalla encendida (`wakelock_plus` en la app). Solo la usa el
/// anfitrion con la sala abierta.
abstract interface class PantallaEncendida {
  Future<void> encender();
  Future<void> apagar();
}

/// Una mesa abierta por este movil.
abstract interface class MesaAnfitrionAbierto {
  HostSession get session;

  /// IP (y puerto, solo si no es el de siempre) que se da a quien no consigue
  /// entrar con el codigo; `null` si no aplica (red en memoria).
  String? get direccion;

  /// Cierra el servidor (sockets) ademas de la sesion.
  Future<void> cerrar();
}

/// Estado del enlace de un invitado con la mesa.
enum MesaEnlaceEstado {
  conectado,

  /// Se corto la conexion y se reintenta sola (2 min, §3.5).
  reconectando,

  /// Se acabo la ventana de reintentos.
  perdido,

  /// Cerrado para siempre (salida, quitado, mesa cerrada, rechazo).
  cerrado,
}

/// La conexion de un invitado: abre el canal, hace entrar a su `ClientCore` y,
/// si la red lo soporta, reconecta sola.
abstract interface class MesaEnlace {
  /// `true` si, al cortarse la conexion, se reintenta sin que nadie lo pida.
  bool get reconectaSolo;

  /// Cambios de estado tras sentarse.
  Stream<MesaEnlaceEstado> get estado;

  /// Abre la conexion y espera la bienvenida. Lanza [MesaRedError] si no
  /// encuentra la mesa o `ConexionRechazada` si no le dejan entrar. Se puede
  /// volver a llamar tras un corte definitivo.
  Future<void> conectar();

  /// Corta la conexion y no reintenta.
  Future<void> cerrar();
}

/// Lo que el controlador necesita de la red. La de sockets es `MesaRedWs`; en
/// tests, `MesaRedMemoria`.
abstract interface class MesaRed {
  /// Abre una mesa. Lanza [MesaRedError] si no puede (sin Wi-Fi, permiso...).
  Future<MesaAnfitrionAbierto> abrir({
    required String nombre,
    required Map<String, int> juegos,
    required MesaModo modo,
  });

  /// Enlace de [core] con la mesa [codigo] ([ip] completa, opcional, con
  /// puerto si se quiere). No conecta hasta `conectar()`.
  MesaEnlace unir(ClientCore core, RoomCode codigo, {String? ip});
}
