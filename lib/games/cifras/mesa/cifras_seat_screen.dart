import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consequences/consequences.dart';
import '../../../core/mesa/local_transport.dart' show TableTransport;
import '../../../core/mesa/mesa_controller.dart';
import '../../../core/mesa/mesa_state.dart';
import '../../../core/mesa/protocol.dart' show Asiento, MesaInfo, MesaModo;
import '../../../core/mesa/table_game.dart' show RejectedAction;
import '../../../core/mesa/ui/mesa_partida_marco.dart';
import '../../../core/mesa/ui/mesa_widgets.dart' show MesaEspera;
import '../cifras_texts.dart';
import '../domain/cifras_table.dart';
import 'cifras_seat_pages.dart';

/// Pantalla de un asiento del juego de cifras en la Mesa (B7.2): M1 A ojo, M2 Más o
/// menos y M3 El farol. Cada móvil enseña solo su parte: su respuesta o voto, el
/// estado de los demás y, al revelar, el resultado de todos a la vez. [transport]
/// es el del anfitrión o el de un invitado: la pantalla no los distingue.
class CifrasSeatScreen extends ConsumerStatefulWidget {
  const CifrasSeatScreen({super.key, required this.transport});

  final TableTransport<dynamic, dynamic> transport;

  @override
  ConsumerState<CifrasSeatScreen> createState() => _CifrasSeatScreenState();
}

class _CifrasSeatScreenState extends ConsumerState<CifrasSeatScreen> {
  CifrasView? _vista;
  StreamSubscription<CifrasView>? _sub;

  @override
  void initState() {
    super.initState();
    _suscribir();
  }

  @override
  void didUpdateWidget(CifrasSeatScreen old) {
    super.didUpdateWidget(old);
    if (!identical(old.transport, widget.transport)) {
      _vista = null;
      _suscribir();
    }
  }

  void _suscribir() {
    unawaited(_sub?.cancel());
    _sub = widget.transport.views.cast<CifrasView>().listen((v) {
      if (mounted) setState(() => _vista = v);
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  /// Envía una intención al anfitrión. Si las reglas la rechazan (p. ej. otro
  /// móvil ya pulsó "Revelar") el estado no cambia y no hay nada que hacer.
  Future<void> _enviar(CifrasAccion accion) async {
    try {
      await widget.transport.send(accion);
    } on RejectedAction {
      // Otro asiento se adelantó: la vista siguiente ya lo refleja.
    } on StateError {
      // La mesa se cerró mientras se enviaba.
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(mesaControllerProvider);
    final (MesaInfo? info, bool anfitrion) = switch (estado) {
      MesaEnPartida(:final info, :final rol) => (info, rol == MesaRol.anfitrion),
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
      titulo: v == null ? CifrasTexts.titulo : CifrasTexts.tituloRonda(v.ronda),
      child: v == null
          ? const MesaEspera(CifrasTexts.barajando)
          : CifrasSeatPagina(
              datos: CifrasSeatDatos(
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
