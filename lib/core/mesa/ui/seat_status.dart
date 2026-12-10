// Estado de los asientos durante una fase con respuesta (B7.1): quien ya
// respondio, a quien se espera y quien esta "Sin conexion", con el boton
// "Seguir sin X" solo para quien abre la mesa (plan §3.5). Sin logica de juego:
// cada juego dice que asientos faltan y de que clase es la espera.
//
// - `MesaSeatStatus`: vista pura, con el boton si recibe `onSeguirSin`.
// - `MesaSeatStatusMesa`: la misma vista enchufada al `MesaController` (asientos
//   de la mesa; `seguirSin` solo si este movil es el de quien abre la mesa).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../host_core.dart' show kHostSeatId;
import '../mesa_controller.dart';
import '../mesa_state.dart';
import '../mesa_texts.dart';
import '../protocol.dart' show MesaModo;

/// Segundos que hay que esperar a alguien conectado antes de poder seguir sin
/// el (con su asiento sin conexion se puede al momento). Plan §3.5.
const int kMesaSeguirSinSegundos = 20;

/// Textos de los componentes de partida de la Mesa (estado de los asientos,
/// respuesta oculta y voto secreto). Revisados en B9; se quedan aquí para no
/// cambiar los identificadores que usan las pantallas y los tests.
abstract final class MesaComponentTexts {
  static const yaRespondio = 'Ya respondió';
  static const yaHaVotado = 'Ya ha votado';
  static const esperando = 'Esperando';
  static const noRespondio = 'Sin respuesta';
  static const elige = 'Elige una opción';
  static const votoSecreto = 'Tu voto es secreto.';
  static const confirmarVoto = 'Confirmar voto';
  static const respuestas = 'Respuestas';

  static String tuRespuesta(String valor) => 'Tu respuesta: $valor';
}

enum MesaEstadoAsiento {
  /// Ya hizo lo que se pedia.
  respondio,

  /// Conectado y sin responder.
  espera,

  /// Su movil no contesta.
  sinConexion,
}

class MesaAsientoEstado {
  const MesaAsientoEstado({
    required this.id,
    required this.nombre,
    required this.color,
    required this.estado,
    this.esMio = false,
  });

  final String id;
  final String nombre;

  /// Color del asiento (ARGB), el mismo de la sala.
  final int color;
  final MesaEstadoAsiento estado;

  /// Este asiento es el de quien mira la pantalla.
  final bool esMio;
}

/// El punto de color de un asiento (decorativo, sin semantica).
class MesaAsientoPunto extends StatelessWidget {
  const MesaAsientoPunto({
    super.key,
    required this.color,
    this.apagado = false,
  });

  final int color;
  final bool apagado;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: Color(color).withValues(alpha: apagado ? 0.35 : 1),
        shape: BoxShape.circle,
      ),
    ),
  );
}

/// Quien ha respondido y a quien se espera. Los asientos que ya no cuentan en la
/// fase ("Seguir sin X" aplicado) no se pasan.
class MesaSeatStatus extends StatefulWidget {
  const MesaSeatStatus({
    super.key,
    required this.asientos,
    this.onSeguirSin,
    this.retos = false,
    this.esVoto = false,
    this.etiquetaRespondio = MesaComponentTexts.yaRespondio,
    this.segundosEsperados = 0,
    this.faseKey,
  });

  final List<MesaAsientoEstado> asientos;

  /// `null` salvo en el movil de quien abre la mesa: sin el, no hay boton.
  final ValueChanged<String>? onSeguirSin;

  /// La mesa juega a Retos (cambia lo que se explica bajo el boton).
  final bool retos;

  /// La espera es de una votacion (se explica "sigue sin el voto de X").
  final bool esVoto;

  /// Lo que se dice de quien ya hizo su parte ("Ya respondió", "Ya ha votado").
  final String etiquetaRespondio;

  /// Segundos que ya lleva la fase esperando, si la pantalla nace a mitad.
  final int segundosEsperados;

  /// Cambia con cada fase con respuesta: reinicia la cuenta de espera.
  final Object? faseKey;

  @override
  State<MesaSeatStatus> createState() => _MesaSeatStatusState();
}

class _MesaSeatStatusState extends State<MesaSeatStatus> {
  Timer? _timer;
  late int _seg = widget.segundosEsperados;

  bool get _hayQueContar =>
      widget.onSeguirSin != null &&
      _seg < kMesaSeguirSinSegundos &&
      widget.asientos.any(
        (a) => a.estado == MesaEstadoAsiento.espera && !a.esMio,
      );

  void _ajustarTimer() {
    if (_hayQueContar) {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seg++);
        if (!_hayQueContar) _parar();
      });
    } else {
      _parar();
    }
  }

  void _parar() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void initState() {
    super.initState();
    _ajustarTimer();
  }

  @override
  void didUpdateWidget(MesaSeatStatus old) {
    super.didUpdateWidget(old);
    if (old.faseKey != widget.faseKey) {
      _seg = widget.segundosEsperados;
    }
    _ajustarTimer();
  }

  @override
  void dispose() {
    _parar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final faltan = [
      for (final a in widget.asientos)
        if (a.estado != MesaEstadoAsiento.respondio) a.nombre,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (faltan.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                MesaTexts.esperandoA(faltan),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        for (final a in widget.asientos) _fila(a),
      ],
    );
  }

  Widget _fila(MesaAsientoEstado a) {
    final puedeSaltar =
        widget.onSeguirSin != null &&
        !a.esMio &&
        a.estado != MesaEstadoAsiento.respondio;
    final activo =
        a.estado == MesaEstadoAsiento.sinConexion ||
        _seg >= kMesaSeguirSinSegundos;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cabecera(
                asiento: a,
                etiquetaRespondio: widget.etiquetaRespondio,
              ),
              if (puedeSaltar) ...[
                const SizedBox(height: 4),
                OutlinedButton(
                  onPressed: activo ? () => widget.onSeguirSin!(a.id) : null,
                  child: Text(
                    activo
                        ? MesaTexts.seguirSin(a.nombre)
                        : MesaTexts.seguirSinCuenta(
                            a.nombre,
                            kMesaSeguirSinSegundos - _seg,
                          ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    widget.esVoto
                        ? MesaTexts.seguirSinVoto(a.nombre)
                        : MesaTexts.seguirSinAyuda(
                            a.nombre,
                            retos: widget.retos,
                          ),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.asiento, required this.etiquetaRespondio});

  final MesaAsientoEstado asiento;
  final String etiquetaRespondio;

  @override
  Widget build(BuildContext context) {
    final a = asiento;
    final (texto, color, icono) = switch (a.estado) {
      MesaEstadoAsiento.respondio => (
        etiquetaRespondio,
        AppColors.success,
        AppIcon.checkCircle,
      ),
      MesaEstadoAsiento.espera => (
        MesaComponentTexts.esperando,
        AppColors.textMuted,
        null,
      ),
      MesaEstadoAsiento.sinConexion => (
        MesaTexts.sinConexion,
        AppColors.danger,
        AppIcon.cancel,
      ),
    };
    final nombre = a.esMio ? '${a.nombre} · ${MesaTexts.tu}' : a.nombre;
    return Semantics(
      container: true,
      label: '$nombre, $texto',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            MesaAsientoPunto(
              color: a.color,
              apagado: a.estado == MesaEstadoAsiento.sinConexion,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: a.estado == MesaEstadoAsiento.sinConexion
                          ? AppColors.textMuted
                          : AppColors.text,
                    ),
                  ),
                  Text(texto, style: TextStyle(fontSize: 13, color: color)),
                ],
              ),
            ),
            if (icono != null) icono.widget(size: 24),
          ],
        ),
      ),
    );
  }
}

/// `MesaSeatStatus` con los asientos de la mesa en curso. El boton "Seguir sin X"
/// sale solo si este movil abrio la mesa y llama a `MesaController.seguirSin`.
class MesaSeatStatusMesa extends ConsumerWidget {
  const MesaSeatStatusMesa({
    super.key,
    required this.yo,
    required this.respondieron,
    this.esperados,
    this.esVoto = false,
    this.etiquetaRespondio = MesaComponentTexts.yaRespondio,
    this.segundosEsperados = 0,
    this.faseKey,
  });

  /// Asiento de este movil (`TableTransport.me`).
  final String yo;

  /// Asientos que ya han hecho su parte en esta fase.
  final Set<String> respondieron;

  /// Asientos de los que depende la fase; `null` = todos los de la mesa.
  final Set<String>? esperados;

  final bool esVoto;
  final String etiquetaRespondio;
  final int segundosEsperados;
  final Object? faseKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(mesaControllerProvider);
    final (info, rol) = switch (s) {
      MesaEnPartida(:final info, :final rol) => (info, rol),
      MesaSala(:final info, :final rol) => (info, rol),
      _ => (null, null),
    };
    if (info == null) return const SizedBox.shrink();
    final asientos = [
      for (final a in info.asientos)
        if (esperados == null || esperados!.contains(a.id))
          MesaAsientoEstado(
            id: a.id,
            nombre: a.nombre,
            color: a.color,
            esMio: a.id == yo,
            estado: respondieron.contains(a.id)
                ? MesaEstadoAsiento.respondio
                : a.conectado || a.id == kHostSeatId
                ? MesaEstadoAsiento.espera
                : MesaEstadoAsiento.sinConexion,
          ),
    ];
    return MesaSeatStatus(
      asientos: asientos,
      onSeguirSin: rol == MesaRol.anfitrion
          ? ref.read(mesaControllerProvider.notifier).seguirSin
          : null,
      retos: info.modo == MesaModo.retos,
      esVoto: esVoto,
      etiquetaRespondio: etiquetaRespondio,
      segundosEsperados: segundosEsperados,
      faseKey: faseKey,
    );
  }
}
