// B6.1: controlador de la Mesa (Riverpod) sobre el transporte en memoria.
// Estos tests importan Flutter (riverpod, wakelock): los ejecuta el CI con
// `flutter test`; el arnes de Dart puro (tools/dart_test_puro.ps1) los salta.
// La logica pura esta en mesa_state_test.dart. Solo ASCII a proposito.
import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/mesa/memory_transport.dart';
import 'package:habinson/core/mesa/mesa_controller.dart';
import 'package:habinson/core/mesa/mesa_flag.dart';
import 'package:habinson/core/mesa/mesa_red_memoria.dart';
import 'package:habinson/core/mesa/mesa_state.dart';
import 'package:habinson/core/mesa/protocol.dart';
import 'package:habinson/core/mesa/table_game.dart';

// --- Juego de juguete ------------------------------------------------------------

class ToyGame extends TableGame<int, String, Map<String, Object?>> {
  @override
  String get gameId => 'toy';

  @override
  int get version => 1;

  @override
  int start(TableConfig c, List<Seat> seats, Random rng) => 0;

  @override
  int apply(int s, SeatId by, String action) => s + 1;

  @override
  int onSeatGone(int s, SeatId seat) => s;

  @override
  Map<String, Object?> viewFor(int s, SeatId seat) => {
        'fase': 'jugando',
        'publico': {'count': s},
        'privado': {'yo': seat},
      };

  @override
  Object? actionToJson(String a) => {'t': a};

  @override
  String actionFromJson(Object? json) => (json as Map)['t'] as String;

  @override
  Object? viewToJson(Map<String, Object?> v) => v;

  @override
  Map<String, Object?> viewFromJson(Object? json) =>
      Map<String, Object?>.from(json as Map);
}

// --- Dobles de las dependencias de plataforma -----------------------------------

class AlmacenMem implements MesaAlmacen {
  final datos = <String, String>{};

  @override
  String? leer(String clave) => datos[clave];

  @override
  Future<void> escribir(String clave, String valor) async => datos[clave] = valor;

  @override
  Future<void> borrar(String clave) async => datos.remove(clave);
}

class PantallaFalsa implements PantallaEncendida {
  int encendidas = 0;
  int apagadas = 0;
  bool get encendida => encendidas > apagadas;

  @override
  Future<void> encender() async => encendidas++;

  @override
  Future<void> apagar() async => apagadas++;
}

class Reloj {
  DateTime ahora = DateTime.utc(2026, 12, 9, 12);
  void avanzar(Duration d) => ahora = ahora.add(d);
  DateTime call() => ahora;
}

/// Un movil: su contenedor Riverpod, su almacen y su pantalla.
class Movil {
  Movil(
    this.red,
    this.reloj, {
    bool mesa = true,
    AlmacenMem? almacen,
    Stream<void>? tick,
  })  : almacen = almacen ?? AlmacenMem(),
        pantalla = PantallaFalsa() {
    container = ProviderContainer(overrides: [
      mesaEnabledProvider.overrideWithValue(mesa),
      mesaRedProvider.overrideWithValue(red),
      mesaAlmacenProvider.overrideWithValue(this.almacen),
      pantallaEncendidaProvider.overrideWithValue(pantalla),
      mesaRelojProvider.overrideWithValue(reloj.call),
      if (tick != null) mesaTickProvider.overrideWithValue(tick),
    ]);
  }

  final MesaRedMemoria red;
  final Reloj reloj;
  final AlmacenMem almacen;
  final PantallaFalsa pantalla;
  late final ProviderContainer container;

  MesaController get ctrl => container.read(mesaControllerProvider.notifier);
  MesaState get estado => container.read(mesaControllerProvider);

  /// Mantiene viva la suscripcion (los providers de Riverpod 3 se pausan sin
  /// oyentes) y registra la secuencia de estados.
  List<MesaState> historial() {
    final h = <MesaState>[];
    container.listen(mesaControllerProvider, (_, n) => h.add(n));
    return h;
  }
}

Future<void> pump(MesaRedMemoria red) async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
    await red.session?.settled();
  }
}

const _juegos = {'toy': 1};

void main() {
  late MesaRedMemoria red;
  late Reloj reloj;
  final moviles = <Movil>[];

  Movil nuevoMovil({bool mesa = true, AlmacenMem? almacen, Stream<void>? tick}) {
    final m = Movil(red, reloj, mesa: mesa, almacen: almacen, tick: tick);
    m.container.listen(mesaControllerProvider, (_, _) {});
    moviles.add(m);
    return m;
  }

  setUp(() {
    reloj = Reloj();
    red = MesaRedMemoria(clock: reloj.call);
  });

  tearDown(() async {
    for (final m in moviles) {
      m.container.dispose();
    }
    moviles.clear();
    await red.session?.close();
  });

  Future<Movil> anfitrionAbierto({
    ConsequenceMode modo = ConsequenceMode.puntos,
    Stream<void>? tick,
  }) async {
    final a = nuevoMovil(tick: tick);
    await a.ctrl.abrir(nombre: 'Javi', modo: modo, juegos: _juegos);
    await pump(red);
    return a;
  }

  Future<Movil> invitadoSentado({
    String nombre = 'Ana',
    AlmacenMem? almacen,
    String codigo = 'ktr-37',
  }) async {
    final g = nuevoMovil(almacen: almacen);
    await g.ctrl.unirse(codigo: codigo, nombre: nombre, juegos: _juegos);
    await pump(red);
    return g;
  }

  group('interruptor', () {
    test('la Mesa esta apagada por defecto', () {
      expect(kMesaEnabled, isFalse);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(mesaEnabledProvider), isFalse);
    });

    test('con el interruptor apagado no se abre ni se une nada', () async {
      final m = nuevoMovil(mesa: false);
      await m.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      await m.ctrl.unirse(codigo: 'KTR-37', nombre: 'Ana', juegos: _juegos);
      expect(m.estado, isA<MesaSinMesa>());
      expect(red.abiertas, 0);
      expect(red.conexiones, 0);
      expect(m.pantalla.encendidas, 0);
    });
  });

  group('anfitrion', () {
    test('empieza sin mesa', () {
      final m = nuevoMovil();
      expect(m.estado, isA<MesaSinMesa>());
    });

    test('abrir pasa por creando y llega a la sala con su codigo', () async {
      final a = nuevoMovil();
      final h = a.historial();
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      expect(h.first, isA<MesaCreando>());
      expect((h.first as MesaCreando).rol, MesaRol.anfitrion);
      final s = a.estado as MesaSala;
      expect(s.rol, MesaRol.anfitrion);
      expect(s.codigo, 'KTR-37');
      expect(s.info.asientos.single.nombre, 'Javi');
      expect(s.info.modo, MesaModo.puntos);
      expect(s.avisoEnFichas, isFalse);
    });

    test('Retos se respeta', () async {
      final a = await anfitrionAbierto(modo: ConsequenceMode.retos);
      expect((a.estado as MesaSala).info.modo, MesaModo.retos);
      expect(red.modoPedido, MesaModo.retos);
    });

    test('Sorbos se trata como Fichas y se avisa', () async {
      final a = await anfitrionAbierto(modo: ConsequenceMode.sorbos);
      expect(red.modoPedido, MesaModo.puntos);
      final s = a.estado as MesaSala;
      expect(s.info.modo, MesaModo.puntos);
      expect(s.avisoEnFichas, isTrue);
    });

    test('guarda el ultimo nombre usado', () async {
      final a = await anfitrionAbierto();
      expect(a.almacen.datos[kMesaNombreKey], 'Javi');
      expect(a.ctrl.nombreGuardado(), 'Javi');
    });

    test('abrir dos veces no abre dos mesas', () async {
      final a = await anfitrionAbierto();
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      expect(red.abiertas, 1);
    });

    test('un fallo de red es un error con motivo, sin pantalla encendida', () async {
      red.falloAlAbrir = const MesaRedError(MesaErrorMotivo.sinWifi);
      final a = nuevoMovil();
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      expect((a.estado as MesaError).motivo, MesaErrorMotivo.sinWifi);
      expect(a.pantalla.encendidas, 0);
    });

    test('cualquier otra excepcion es "no se pudo abrir"', () async {
      red.falloAlAbrir = StateError('puerto ocupado');
      final a = nuevoMovil();
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      expect((a.estado as MesaError).motivo, MesaErrorMotivo.noSePudoAbrir);
    });

    test('desde un error se puede reiniciar y volver a abrir', () async {
      red.falloAlAbrir = StateError('x');
      final a = nuevoMovil();
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      red.falloAlAbrir = null;
      a.ctrl.reiniciar();
      expect(a.estado, isA<MesaSinMesa>());
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      expect(a.estado, isA<MesaSala>());
    });

    test('la sala se actualiza cuando alguien se sienta', () async {
      final a = await anfitrionAbierto();
      await invitadoSentado();
      final s = a.estado as MesaSala;
      expect(s.info.asientos.map((x) => x.nombre), ['Javi', 'Ana']);
    });

    test('cerrar la mesa vuelve a sin mesa y cierra la sala', () async {
      final a = await anfitrionAbierto();
      await a.ctrl.cerrarMesa();
      expect(a.estado, isA<MesaSinMesa>());
      expect(red.cerradas, 1);
    });
  });

  group('pantalla encendida (solo el anfitrion con la sala abierta)', () {
    test('se enciende al abrir la sala y se apaga al cerrarla', () async {
      final a = nuevoMovil();
      final h = a.historial();
      await a.ctrl.abrir(nombre: 'Javi', modo: ConsequenceMode.puntos, juegos: _juegos);
      expect(h.first, isA<MesaCreando>());
      expect(a.pantalla.encendida, isTrue);
      expect(a.pantalla.encendidas, 1);
      await a.ctrl.cerrarMesa();
      expect(a.pantalla.encendida, isFalse);
    });

    test('sigue encendida durante la partida', () async {
      final a = await anfitrionAbierto();
      await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      expect(a.estado, isA<MesaEnPartida>());
      expect(a.pantalla.encendida, isTrue);
      expect(a.pantalla.encendidas, 1);
    });

    test('un invitado nunca la enciende', () async {
      await anfitrionAbierto();
      final g = await invitadoSentado();
      expect(g.pantalla.encendidas, 0);
      await g.ctrl.salir();
      expect(g.pantalla.encendidas, 0);
    });

    test('se apaga si se destruye el controlador con la sala abierta', () async {
      final a = await anfitrionAbierto();
      a.container.dispose();
      expect(a.pantalla.encendida, isFalse);
      expect(red.cerradas, 1);
    });
  });

  group('invitado', () {
    test('se une, queda sentado y guarda su token 2 h', () async {
      await anfitrionAbierto();
      final g = nuevoMovil();
      final h = g.historial();
      await g.ctrl.unirse(codigo: 'ktr 37', nombre: 'Ana', juegos: _juegos);
      await pump(red);
      expect(h.first, isA<MesaCreando>());
      expect((h.first as MesaCreando).rol, MesaRol.invitado);
      final s = g.estado as MesaSala;
      expect(s.rol, MesaRol.invitado);
      expect(s.codigo, 'KTR-37');
      expect(s.info.asientos.map((x) => x.nombre), ['Javi', 'Ana']);
      final t = g.ctrl.tokenVigente('KTR-37')!;
      expect(t.token, isNotEmpty);
      expect(t.expiraEn, reloj.ahora.add(const Duration(hours: 2)));
      expect(g.almacen.datos.keys.toSet(), {kMesaTokenKey, kMesaNombreKey});
    });

    test('el token es de esa mesa y caduca a las 2 h', () async {
      await anfitrionAbierto();
      final g = await invitadoSentado();
      expect(g.ctrl.tokenVigente('ABC-37'), isNull);
      reloj.avanzar(const Duration(hours: 1, minutes: 59));
      expect(g.ctrl.tokenVigente('KTR-37'), isNotNull);
      reloj.avanzar(const Duration(minutes: 2));
      expect(g.ctrl.tokenVigente('KTR-37'), isNull);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isFalse);
    });

    test('un codigo mal escrito es un error y no toca la red', () async {
      final g = nuevoMovil();
      await g.ctrl.unirse(codigo: 'KT', nombre: 'Ana', juegos: _juegos);
      expect((g.estado as MesaError).motivo, MesaErrorMotivo.codigoNoValido);
      expect(red.conexiones, 0);
    });

    test('sin mesa abierta: no se encuentra', () async {
      final g = nuevoMovil();
      await g.ctrl.unirse(codigo: 'KTR-37', nombre: 'Ana', juegos: _juegos);
      expect((g.estado as MesaError).motivo, MesaErrorMotivo.noSeEncuentra);
    });

    test('letras equivocadas: codigo equivocado', () async {
      await anfitrionAbierto();
      final g = nuevoMovil();
      await g.ctrl.unirse(codigo: 'ABC-37', nombre: 'Ana', juegos: _juegos);
      expect((g.estado as MesaError).motivo, MesaErrorMotivo.codigoEquivocado);
    });

    test('con la partida empezada: en partida', () async {
      final a = await anfitrionAbierto();
      a.ctrl.empezar(ToyGame());
      final g = nuevoMovil();
      await g.ctrl.unirse(codigo: 'KTR-37', nombre: 'Ana', juegos: _juegos);
      expect((g.estado as MesaError).motivo, MesaErrorMotivo.enPartida);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isFalse);
    });

    test('salir voluntariamente borra el token guardado', () async {
      await anfitrionAbierto();
      final g = await invitadoSentado();
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isTrue);
      await g.ctrl.salir();
      await pump(red);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isFalse);
      expect(g.ctrl.tokenVigente('KTR-37'), isNull);
    });

    test('salir lleva a sin mesa y deja la sala', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      await g.ctrl.salir();
      await pump(red);
      expect(g.estado, isA<MesaSinMesa>());
      expect((a.estado as MesaSala).info.asientos.length, 1);
    });
  });

  group('partida', () {
    test('empezar lleva al anfitrion y a los invitados a en partida', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      final t = a.ctrl.empezar(ToyGame());
      await pump(red);
      expect((a.estado as MesaEnPartida).juego, 'toy');
      expect((g.estado as MesaEnPartida).juego, 'toy');
      expect((g.estado as MesaEnPartida).rol, MesaRol.invitado);
      expect(t.me, 's0');
    });

    test('el invitado juega con su transporte', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      final tg = g.ctrl.transporteInvitado(ToyGame());
      expect(tg.me, 's1');
      await tg.send('inc');
      await pump(red);
      final vista = await tg.views.first;
      expect((vista['publico'] as Map)['count'], 1);
    });

    test('terminar devuelve la sala al anfitrion', () async {
      final a = await anfitrionAbierto();
      await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      a.ctrl.terminar();
      await pump(red);
      expect(a.estado, isA<MesaSala>());
    });

    test('el invitado vuelve a la sala cuando el anfitrion termina', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      expect(g.estado, isA<MesaEnPartida>());
      a.ctrl.terminar();
      await pump(red);
      expect(g.estado, isA<MesaSala>());
      expect((g.estado as MesaSala).info.enPartida, isFalse);
    });

    test('un invitado no termina la partida por su cuenta', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      g.ctrl.volverASala();
      expect(g.estado, isA<MesaEnPartida>());
    });

    test('una segunda partida vuelve a llevar al invitado a en partida', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      a.ctrl.terminar();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      expect((g.estado as MesaEnPartida).juego, 'toy');
    });

    test('empezar fuera de la sala del anfitrion es un error de uso', () async {
      final g = nuevoMovil();
      expect(() => g.ctrl.empezar(ToyGame()), throwsStateError);
      await anfitrionAbierto();
      final inv = await invitadoSentado();
      expect(() => inv.ctrl.empezar(ToyGame()), throwsStateError);
    });
  });

  group('cierres del invitado', () {
    test('quitar de la mesa: cerrada y token borrado', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      await a.ctrl.quitar('s1');
      await pump(red);
      expect((g.estado as MesaCerrada).cierre, MesaCierre.quitado);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isFalse);
    });

    test('el anfitrion cierra la mesa: cerrada y token borrado', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      await a.ctrl.cerrarMesa();
      await pump(red);
      expect((g.estado as MesaCerrada).cierre, MesaCierre.mesaCerrada);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isFalse);
    });

    test('desde cerrada se reinicia a sin mesa', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      await a.ctrl.cerrarMesa();
      await pump(red);
      g.ctrl.reiniciar();
      expect(g.estado, isA<MesaSinMesa>());
    });

    test('se pierde la conexion: cerrada, token intacto y se puede reconectar', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      await g.ctrl.cliente!.canal!.close();
      await pump(red);
      expect((g.estado as MesaCerrada).cierre, MesaCierre.conexionPerdida);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isTrue);

      await g.ctrl.reconectar();
      await pump(red);
      final s = g.estado as MesaEnPartida;
      expect(s.juego, 'toy');
      expect(g.ctrl.cliente!.asiento, 's1');
      expect((a.estado as MesaEnPartida).info.asientos.length, 2);
    });

    test('con reconexion automatica un corte no cierra la mesa', () async {
      red.reconecta = true;
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      await g.ctrl.cliente!.canal!.close();
      await pump(red);
      final s = g.estado as MesaEnPartida;
      expect(s.reconectando, isTrue);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isTrue);

      // El enlace vuelve a entrar: el estado se rehace sin "reconectando".
      await conectarEnMemoria(red.session!, g.ctrl.cliente!);
      red.estados.add(MesaEnlaceEstado.conectado);
      await pump(red);
      final vuelto = g.estado as MesaEnPartida;
      expect(vuelto.reconectando, isFalse);
      expect(vuelto.juego, 'toy');
    });

    test('con reconexion automatica, si el enlace se rinde la mesa se cierra', () async {
      red.reconecta = true;
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      await g.ctrl.cliente!.canal!.close();
      await pump(red);
      red.estados.add(MesaEnlaceEstado.perdido);
      expect((g.estado as MesaCerrada).cierre, MesaCierre.conexionPerdida);
      expect(g.almacen.datos.containsKey(kMesaTokenKey), isTrue);
    });

    test('con reconexion automatica, quitar de la mesa sigue cerrando', () async {
      red.reconecta = true;
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      await a.ctrl.quitar('s1');
      await pump(red);
      expect((g.estado as MesaCerrada).cierre, MesaCierre.quitado);
    });

    test('tras reiniciar la app el invitado recupera su asiento con el token', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      final almacen = g.almacen;
      g.container.dispose();

      final g2 = await invitadoSentado(almacen: almacen);
      expect((g2.estado as MesaEnPartida).juego, 'toy');
      expect(g2.ctrl.cliente!.asiento, 's1');
    });

    test('con el token caducado ya no recupera el asiento', () async {
      final a = await anfitrionAbierto();
      final g = await invitadoSentado();
      a.ctrl.empezar(ToyGame());
      await pump(red);
      final almacen = g.almacen;
      g.container.dispose();
      reloj.avanzar(const Duration(hours: 2, minutes: 1));

      final g2 = nuevoMovil(almacen: almacen);
      await g2.ctrl.unirse(codigo: 'KTR-37', nombre: 'Ana', juegos: _juegos);
      expect((g2.estado as MesaError).motivo, MesaErrorMotivo.enPartida);
    });
  });

  group('plazos del anfitrion', () {
    test('cada tick revisa los plazos: 15 s sin respuesta = sin conexion', () async {
      final tick = StreamController<void>.broadcast();
      addTearDown(tick.close);
      final a = await anfitrionAbierto(tick: tick.stream);
      await invitadoSentado();
      expect((a.estado as MesaSala).info.asientos.last.conectado, isTrue);
      reloj.avanzar(const Duration(seconds: 20));
      tick.add(null);
      await pump(red);
      expect((a.estado as MesaSala).info.asientos.last.conectado, isFalse);
    });
  });
}
