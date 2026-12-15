import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consequences/consequences.dart';
import '../../../core/mesa/table_game.dart';
import '../../../core/mesa/ui/mesa_widgets.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/settings/app_feedback.dart';
import '../cifras_deck_provider.dart';
import '../cifras_store.dart';
import '../cifras_texts.dart';
import '../domain/cifras_table.dart';

/// Ajustes del juego de cifras en la sala de la Mesa (B7.2): mecánica y rondas.
/// El mazo sale de `cifrasDeckProvider` y va dentro de la configuración que
/// recibe `CifrasTable.start`. Avisa con [alCambiar] de la configuración, o de
/// `null` mientras no se pueda empezar (mazo sin cargar o pocos asientos).
class CifrasMesaOpciones extends ConsumerStatefulWidget {
  const CifrasMesaOpciones({
    super.key,
    required this.modo,
    required this.jugadores,
    required this.alCambiar,
  });

  /// Solo `puntos` en la Mesa por ahora (Tragos llega en la fase 4).
  final ConsequenceMode modo;

  /// Asientos conectados ahora.
  final int jugadores;
  final ValueChanged<TableConfig?> alCambiar;

  @override
  ConsumerState<CifrasMesaOpciones> createState() => _CifrasMesaOpcionesState();
}

class _CifrasMesaOpcionesState extends ConsumerState<CifrasMesaOpciones> {
  CifrasMecanica _mecanica = CifrasMecanica.aOjo;
  int _rondas = kCifrasRondas;
  Object? _ultima;

  bool _jugable(CifrasMecanica m) => m.admite(widget.jugadores);

  void _notificar(Object clave, TableConfig? config) {
    if (clave == _ultima) return;
    _ultima = clave;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.alCambiar(config);
    });
  }

  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(cifrasDeckProvider);
    final items = deck.asData?.value.items;
    final disponibles = CifrasMecanica.disponiblesEn(widget.modo);
    // La elegida puede no valer ahora (se fue alguien, otro modo).
    final mecanica = disponibles.contains(_mecanica) && _jugable(_mecanica)
        ? _mecanica
        : CifrasMecanica.aOjo;
    final listo = items != null && items.isNotEmpty && _jugable(mecanica);

    _notificar(
      Object.hash(mecanica, _rondas, items?.length ?? -1, listo),
      listo
          ? CifrasConfig(
              mecanica: mecanica,
              items: items,
              rondas: _rondas,
              modo: widget.modo,
              anioMaximo: ref.read(sessionClockProvider)().year,
            ).toTableConfig()
          : null,
    );

    final String? aviso = items == null
        ? (deck.hasError ? CifrasTexts.errorCartas : CifrasTexts.barajando)
        : items.isEmpty
        ? CifrasTexts.sinCartas
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MesaSeccion(CifrasTexts.mecanicaTitulo),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in disponibles)
              ChoiceChip(
                label: Text(CifrasTexts.mecanicaNombre(m)),
                selected: mecanica == m,
                onSelected: _jugable(m)
                    ? (_) {
                        AppFeedback.selection();
                        setState(() => _mecanica = m);
                      }
                    : null,
              ),
          ],
        ),
        MesaNota(CifrasTexts.mecanicaReglas(mecanica, widget.modo)),
        for (final m in disponibles)
          if (!_jugable(m))
            MesaNota(
              '${CifrasTexts.mecanicaNombre(m)}: '
              '${CifrasTexts.necesita(m.minJugadores)}',
              fontSize: 13,
            ),
        const MesaSeccion(CifrasTexts.rondasTitulo),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in kCifrasRondasOpciones)
              ChoiceChip(
                label: Text(CifrasTexts.rondasLabel(n)),
                selected: _rondas == n,
                onSelected: (_) {
                  AppFeedback.selection();
                  setState(() => _rondas = n);
                },
              ),
          ],
        ),
        if (aviso != null) MesaNota(aviso),
      ],
    );
  }
}
