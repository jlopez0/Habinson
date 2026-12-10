import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/consequences/consequences.dart';
import '../../../../core/mesa/local_transport.dart' show TableTransport;
import '../../../../core/mesa/mesa_controller.dart';
import '../../../../core/mesa/mesa_state.dart';
import '../../../../core/mesa/protocol.dart' show Asiento, MesaInfo, MesaModo;
import '../../../../core/mesa/table_game.dart' show RejectedAction;
import '../../../../core/mesa/ui/mesa_partida_marco.dart';
import '../../../../core/mesa/ui/mesa_widgets.dart' show MesaEspera;
import '../infiltrado_mesa_texts.dart';
import '../infiltrado_table.dart';
import 'infiltrado_seat_pages.dart';

/// Pantalla de un asiento de El Infiltrado en la Mesa (B8.2). Cada móvil enseña
/// solo su parte: su rol y su palabra (el infiltrado no la tiene), el debate, su
/// voto secreto, su última oportunidad si le toca y, al terminar, el resultado de
/// todos. [transport] es el del anfitrión o el de un invitado: la pantalla no los
/// distingue.
class InfiltradoSeatScreen extends ConsumerStatefulWidget {
  const InfiltradoSeatScreen({super.key, required this.transport});

  final TableTransport<dynamic, dynamic> transport;

  @override
  ConsumerState<InfiltradoSeatScreen> createState() =>
      _InfiltradoSeatScreenState();
}

class _InfiltradoSeatScreenState extends ConsumerState<InfiltradoSeatScreen> {
  InfiltradoView? _vista;
  StreamSubscription<InfiltradoView>? _sub;

  @override
  void initState() {
    super.initState();
    _suscribir();
  }

  @override
  void didUpdateWidget(InfiltradoSeatScreen old) {
    super.didUpdateWidget(old);
    if (!identical(old.transport, widget.transport)) {
      _vista = null;
      _suscribir();
    }
  }

  void _suscribir() {
    unawaited(_sub?.cancel());
    _sub = widget.transport.views.cast<InfiltradoView>().listen((v) {
      if (mounted) setState(() => _vista = v);
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  /// Envía una intención al anfitrión. Si las reglas la rechazan (otro móvil se
  /// adelantó) el estado no cambia y no hay nada que hacer.
  Future<void> _enviar(InfiltradoAccion accion) async {
    try {
      await widget.transport.send(accion);
    } on RejectedAction {
      // La vista siguiente ya lo refleja.
    } on StateError {
      // La mesa se cerró mientras se enviaba.
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(mesaControllerProvider);
    final (MesaInfo? info, bool anfitrion) = switch (estado) {
      MesaEnPartida(:final info, :final rol) => (
        info,
        rol == MesaRol.anfitrion,
      ),
      MesaSala(:final info, :final rol) => (info, rol == MesaRol.anfitrion),
      _ => (null, false),
    };
    final List<Asiento> asientos = info?.asientos ?? const [];
    // En la Mesa solo hay Fichas y Retos (D31).
    final modo = info?.modo == MesaModo.retos
        ? ConsequenceMode.retos
        : ConsequenceMode.puntos;
    final v = _vista;

    return MesaPartidaMarco(
      titulo: InfiltradoMesaTexts.titulo,
      child: v == null
          ? const MesaEspera(InfiltradoMesaTexts.barajando)
          : InfiltradoSeatPagina(
              datos: InfiltradoSeatDatos(
                v: v,
                asientos: asientos,
                modo: modo,
                enviar: _enviar,
                alVolverASala: anfitrion
                    ? ref.read(mesaControllerProvider.notifier).terminar
                    : null,
              ),
            ),
    );
  }
}
