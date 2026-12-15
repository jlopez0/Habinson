import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/consequences/consequences.dart';
import '../../../../core/content/prompts.dart';
import '../../../../core/mesa/mesa_controller.dart';
import '../../../../core/mesa/mesa_state.dart';
import '../../../../core/mesa/table_game.dart';
import '../../../../core/mesa/ui/mesa_widgets.dart';
import '../../../../core/settings/app_feedback.dart';
import '../../domain/infiltrado_engine.dart';
import '../../infiltrado_store.dart';
import '../infiltrado_mesa_texts.dart';
import '../infiltrado_table.dart';

/// Niveles de palabras que se ofrecen en la Mesa: sin Atrevido (+18), porque en la
/// Mesa no se confirma la mayoría de edad de cada móvil.
const kInfiltradoMesaNiveles = [PromptLevel.suave, PromptLevel.picante];

/// Ajustes de El Infiltrado en la sala de la Mesa (B8.2): infiltrados, nivel de las
/// palabras y reloj del debate. La palabra la elige sola la baraja existente
/// (`infiltradoWordsProvider`, sin repetir las ya jugadas esta noche) y no se
/// enseña a nadie. Avisa con [alCambiar] de la configuración, o de `null` mientras
/// no se pueda empezar (palabras sin cargar o agotadas, pocos asientos).
class InfiltradoMesaOpciones extends ConsumerStatefulWidget {
  const InfiltradoMesaOpciones({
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
  ConsumerState<InfiltradoMesaOpciones> createState() =>
      _InfiltradoMesaOpcionesState();
}

class _InfiltradoMesaOpcionesState
    extends ConsumerState<InfiltradoMesaOpciones> {
  late final ProviderContainer _container;
  int _infiltrados = 1;
  Set<PromptLevel> _niveles = {PromptLevel.suave};
  int _debate = 0;
  InfiltradoWord? _palabra;
  Object? _ultima;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    // Si la sala se cierra porque ha empezado El Infiltrado, la palabra ya está
    // jugada y no se repite en otra ronda de esta noche. Un proveedor no se
    // modifica durante el ciclo de vida de un widget: se hace al acabar el cuadro.
    final p = _palabra;
    if (p != null) {
      final container = _container;
      Future<void>.microtask(() {
        try {
          final s = container.read(mesaControllerProvider);
          if (s is MesaEnPartida && s.juego == kInfiltradoId) {
            container.read(infiltradoUsedProvider.notifier).add(p.id);
          }
        } on StateError {
          // La app se está cerrando: no hay nada que apuntar.
        }
      });
    }
    super.dispose();
  }

  void _notificar(Object clave, TableConfig? config) {
    if (clave == _ultima) return;
    _ultima = clave;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.alCambiar(config);
    });
  }

  void _alternarNivel(PromptLevel n) {
    AppFeedback.selection();
    final nuevo = {..._niveles};
    if (!nuevo.remove(n)) nuevo.add(n);
    if (nuevo.isEmpty) return; // siempre queda un nivel activo
    setState(() {
      _niveles = nuevo;
      _palabra = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palabrasAsync = ref.watch(infiltradoWordsProvider);
    final usadas = ref.watch(infiltradoUsedProvider);
    final palabras = palabrasAsync.asData?.value;
    final disponibles = palabras == null
        ? null
        : availableWords(palabras, _niveles, usadas);
    final agotadas = disponibles != null && disponibles.isEmpty;

    // La palabra elegida sigue valiendo mientras esté disponible.
    if (disponibles != null &&
        disponibles.isNotEmpty &&
        (_palabra == null || !disponibles.any((w) => w.id == _palabra!.id))) {
      _palabra =
          disponibles[ref
              .read(infiltradoRandomProvider)
              .nextInt(disponibles.length)];
    } else if (agotadas) {
      _palabra = null;
    }

    final maxInfiltrados = InfiltradoEngine.maxImpostors(widget.jugadores);
    final infiltrados = _infiltrados.clamp(
      1,
      maxInfiltrados < 1 ? 1 : maxInfiltrados,
    );
    final bastan = widget.jugadores >= InfiltradoEngine.minPlayers;
    final palabra = _palabra;
    final listo = bastan && palabra != null;

    _notificar(
      Object.hash(infiltrados, _debate, palabra?.id, listo),
      listo
          ? InfiltradoConfig(
              palabra: palabra.word,
              categoria: palabra.category,
              infiltrados: infiltrados,
              debateSegundos: _debate,
            ).toTableConfig()
          : null,
    );

    final String? aviso = !bastan
        ? InfiltradoMesaTexts.necesita(InfiltradoEngine.minPlayers)
        : palabras == null
        ? (palabrasAsync.hasError
              ? InfiltradoMesaTexts.errorPalabras
              : InfiltradoMesaTexts.barajandoPalabras)
        : agotadas
        ? InfiltradoMesaTexts.sinPalabras
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MesaNota(InfiltradoMesaTexts.reglas),
        const MesaSeccion(InfiltradoMesaTexts.infiltradosTitulo),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in const [1, 2])
              ChoiceChip(
                label: Text('$n'),
                selected: infiltrados == n,
                onSelected: n <= maxInfiltrados || n == 1
                    ? (_) {
                        AppFeedback.selection();
                        setState(() => _infiltrados = n);
                      }
                    : null,
              ),
          ],
        ),
        if (maxInfiltrados < 2)
          const MesaNota(InfiltradoMesaTexts.dosInfiltrados, fontSize: 13),
        const MesaSeccion(InfiltradoMesaTexts.nivelTitulo),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in kInfiltradoMesaNiveles)
              FilterChip(
                label: Text(
                  n == PromptLevel.suave
                      ? InfiltradoMesaTexts.nivelSuave
                      : InfiltradoMesaTexts.nivelPicante,
                ),
                selected: _niveles.contains(n),
                showCheckmark: false,
                onSelected: (_) => _alternarNivel(n),
              ),
          ],
        ),
        const MesaSeccion(InfiltradoMesaTexts.debateTitulo),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in kDebateOptions)
              ChoiceChip(
                label: Text(
                  s == 0
                      ? InfiltradoMesaTexts.sinReloj
                      : InfiltradoMesaTexts.debateMinutos(s),
                ),
                selected: _debate == s,
                onSelected: (_) {
                  AppFeedback.selection();
                  setState(() => _debate = s);
                },
              ),
          ],
        ),
        if (aviso != null) MesaNota(aviso),
        if (agotadas) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.read(infiltradoUsedProvider.notifier).reset(),
            child: const Text(InfiltradoMesaTexts.barajarDeNuevo),
          ),
        ],
      ],
    );
  }
}
