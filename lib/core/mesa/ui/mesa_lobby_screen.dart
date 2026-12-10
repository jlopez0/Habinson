// Sala de espera de la Mesa (B6.2): codigo e IP bien visibles, asientos con su
// estado, "Quitar de la mesa", y quien abre elige juego entre los comunes y
// empieza. Los invitados ven lo mismo y esperan. Ruta `/mesa/sala` (B6.3).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../consequences/consequences.dart';
import '../../settings/app_feedback.dart';
import '../host_core.dart' show kHostSeatId, kMaxAsientos;
import '../mesa_controller.dart';
import '../mesa_state.dart';
import '../mesa_texts.dart';
import '../protocol.dart';
import '../table_game.dart' show TableConfig;
import 'mesa_juegos.dart';
import 'mesa_widgets.dart';

/// Con menos asientos conectados no se puede empezar.
const int kMesaMinimoParaEmpezar = 2;

class MesaLobbyScreen extends ConsumerStatefulWidget {
  const MesaLobbyScreen({super.key});

  @override
  ConsumerState<MesaLobbyScreen> createState() => _MesaLobbyScreenState();
}

class _MesaLobbyScreenState extends ConsumerState<MesaLobbyScreen> {
  String? _juegoElegido;

  /// Ajustes elegidos por juego (`null` = aun no se puede empezar).
  final Map<String, TableConfig?> _ajustes = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = ref.read(mesaControllerProvider);
      if (s is MesaSinMesa) context.go(MesaRutas.entrada);
      if (s is MesaEnPartida) context.go(MesaRutas.juego(s.juego));
    });
  }

  void _onEstado(MesaState? antes, MesaState s) {
    if (s is MesaEnPartida) {
      context.go(MesaRutas.juego(s.juego));
    } else if (s is MesaSinMesa && antes is! MesaSinMesa) {
      context.go('/');
    }
  }

  /// Atras (tambien el predictivo): pide confirmacion y deja la mesa.
  Future<void> _salir(MesaState s) async {
    final ctrl = ref.read(mesaControllerProvider.notifier);
    if (s is! MesaSala) {
      // Cerrada, error o cargando: no hay nada que confirmar.
      ctrl.reiniciar();
      context.go('/');
      return;
    }
    final anfitrion = s.rol == MesaRol.anfitrion;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(anfitrion ? MesaTexts.cerrarTitulo : MesaTexts.salirTitulo),
        content: Text(anfitrion ? MesaTexts.cerrarCuerpo : MesaTexts.salirCuerpo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(MesaTexts.seguir),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(anfitrion ? MesaTexts.cerrarMesa : MesaTexts.salir),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (anfitrion) {
      await ctrl.cerrarMesa();
    } else {
      await ctrl.salir();
    }
    if (mounted) context.go('/');
  }

  Future<void> _quitar(Asiento a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(MesaTexts.quitarTitulo(a.nombre)),
        content: const Text(MesaTexts.quitarCuerpo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(MesaTexts.seguir),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(MesaTexts.quitar),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await ref.read(mesaControllerProvider.notifier).quitar(a.id);
    }
  }

  void _onAjustes(String juego, TableConfig? config) {
    if (!mounted) return;
    setState(() => _ajustes[juego] = config);
  }

  void _empezar(MesaJuegoDisponible juego) {
    AppFeedback.selection();
    final ctrl = ref.read(mesaControllerProvider.notifier);
    final config = _ajustes[juego.id];
    try {
      if (juego.ajustes != null && config != null && juego.empezarCon != null) {
        juego.empezarCon!(ctrl, config);
      } else {
        juego.empezar(ctrl);
      }
    } on ArgumentError {
      // Alguien se fue justo ahora y ya no hay asientos para esa mecanica: la
      // sala se repinta y el boton se desactiva.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MesaState>(mesaControllerProvider, _onEstado);
    final estado = ref.watch(mesaControllerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _salir(estado);
      },
      child: Scaffold(
        appBar: AppBar(title: const AppTitle(MesaTexts.salaTitulo)),
        body: SafeArea(
          child: switch (estado) {
            MesaSala() => _Sala(
                estado: estado,
                juegoElegido: _juegoElegido,
                ajustes: _ajustes,
                onElegir: (id) => setState(() => _juegoElegido = id),
                onAjustes: _onAjustes,
                onEmpezar: _empezar,
                onQuitar: _quitar,
                onSalir: () => _salir(estado),
              ),
            MesaCerrada(:final cierre) => _Cerrada(cierre: cierre),
            MesaError(:final motivo) => _ErrorSala(motivo: motivo),
            MesaCreando() || MesaSinMesa() || MesaEnPartida() => const Center(
                child: CircularProgressIndicator(),
              ),
          },
        ),
      ),
    );
  }
}

// --- Sala ----------------------------------------------------------------------

class _Sala extends ConsumerWidget {
  const _Sala({
    required this.estado,
    required this.juegoElegido,
    required this.ajustes,
    required this.onElegir,
    required this.onAjustes,
    required this.onEmpezar,
    required this.onQuitar,
    required this.onSalir,
  });

  final MesaSala estado;
  final String? juegoElegido;
  final Map<String, TableConfig?> ajustes;
  final ValueChanged<String> onElegir;
  final void Function(String juego, TableConfig? config) onAjustes;
  final ValueChanged<MesaJuegoDisponible> onEmpezar;
  final ValueChanged<Asiento> onQuitar;
  final VoidCallback onSalir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final anfitrion = estado.rol == MesaRol.anfitrion;
    final info = estado.info;
    final miAsiento = anfitrion
        ? kHostSeatId
        : ref.read(mesaControllerProvider.notifier).cliente?.asiento;
    final conectados = info.asientos.where((a) => a.conectado).length;
    final quienAbre = info.asientos.isEmpty ? '' : info.asientos.first.nombre;

    // Juegos que todos tienen y que este movil sabe arrancar.
    final instalados = ref.watch(mesaJuegosProvider);
    final comunes = [
      for (final j in instalados)
        if (info.juegosComunes.contains(j.id)) j,
    ];
    MesaJuegoDisponible? elegido;
    for (final j in comunes) {
      if (j.id == juegoElegido) elegido = j;
    }
    elegido ??= comunes.isEmpty ? null : comunes.first;
    final constructorAjustes = elegido?.ajustes;
    final faltanAjustes = constructorAjustes != null && ajustes[elegido!.id] == null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        if (estado.reconectando)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MesaMensaje(
              icono: AppIcon.info,
              titulo: MesaTexts.reconectando,
              cuerpo: MesaTexts.conexionPerdida,
            ),
          ),
        if (anfitrion && estado.avisoEnFichas)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: MesaPunto(
              icono: AppIcon.coins,
              texto: MesaTexts.avisoMesaEnFichas,
            ),
          ),
        MesaCodigoGrande(codigo: estado.codigo),
        if (anfitrion) ...[
          const MesaNota(MesaTexts.codigoInstruccion),
          const MesaNota(MesaTexts.mismaRed),
          if (estado.direccion != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SelectableText(
                MesaTexts.ipDeEstaMesa(estado.direccion!),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          const MesaNota(MesaTexts.noSalgasDeLaApp),
        ],
        MesaSeccion(MesaTexts.sentados(info.asientos.length)),
        if (info.asientos.length >= kMaxAsientos)
          MesaNota(MesaTexts.caben(kMaxAsientos)),
        for (final a in info.asientos)
          _AsientoTile(
            asiento: a,
            esMio: a.id == miAsiento,
            puedeQuitar: anfitrion && a.id != kHostSeatId,
            onQuitar: () => onQuitar(a),
          ),
        if (info.asientos.length < 2) const MesaNota(MesaTexts.esperandoGente),
        const MesaSeccion(MesaTexts.modoTitulo),
        Text(
          MesaTexts.modoNombre(retos: info.modo == MesaModo.retos),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        if (anfitrion) ...[
          const MesaSeccion(MesaTexts.eligeJuego),
          if (comunes.isEmpty)
            const MesaNota(MesaTexts.sinJuegosComunes)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final j in comunes)
                  ChoiceChip(
                    label: Text(j.nombre),
                    selected: elegido?.id == j.id,
                    onSelected: (_) {
                      AppFeedback.selection();
                      onElegir(j.id);
                    },
                  ),
              ],
            ),
          if (constructorAjustes != null)
            KeyedSubtree(
              key: ValueKey('ajustes-${elegido!.id}'),
              child: constructorAjustes(
                context,
                modo: info.modo == MesaModo.retos
                    ? ConsequenceMode.retos
                    : ConsequenceMode.puntos,
                jugadores: conectados,
                alCambiar: (c) => onAjustes(elegido!.id, c),
              ),
            ),
          if (conectados < kMesaMinimoParaEmpezar)
            MesaNota(MesaTexts.hacenFalta(kMesaMinimoParaEmpezar)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: elegido == null ||
                    conectados < kMesaMinimoParaEmpezar ||
                    estado.reconectando ||
                    faltanAjustes
                ? null
                : () => onEmpezar(elegido!),
            child: const Text(MesaTexts.empezar, textAlign: TextAlign.center),
          ),
          const MesaNota(MesaTexts.consejoPuntoDeAcceso, fontSize: 13),
          const MesaNota(MesaTexts.consejoWifiPublica, fontSize: 13),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text(
              MesaTexts.esperandoQueEmpiece(quienAbre),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: onSalir,
          child: Text(
            anfitrion ? MesaTexts.cerrarMesa : MesaTexts.salirDeLaMesa,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _AsientoTile extends StatelessWidget {
  const _AsientoTile({
    required this.asiento,
    required this.esMio,
    required this.puedeQuitar,
    required this.onQuitar,
  });

  final Asiento asiento;
  final bool esMio;
  final bool puedeQuitar;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final etiquetas = <String>[
      if (esMio) MesaTexts.tu,
      if (asiento.id == kHostSeatId) MesaTexts.etiquetaAbreLaMesa,
      if (!asiento.conectado) MesaTexts.sinConexion,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: Color(asiento.color).withValues(
                    alpha: asiento.conectado ? 1 : 0.35,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asiento.nombre,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: asiento.conectado
                            ? AppColors.text
                            : AppColors.textMuted,
                      ),
                    ),
                    if (etiquetas.isNotEmpty)
                      Text(
                        etiquetas.join(' · '),
                        style: TextStyle(
                          fontSize: 13,
                          color: asiento.conectado
                              ? AppColors.textMuted
                              : AppColors.danger,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (puedeQuitar)
              IconButton(
                tooltip: '${MesaTexts.quitarDeLaMesa}: ${asiento.nombre}',
                icon: AppIcon.close.widget(),
                onPressed: onQuitar,
              ),
          ],
        ),
      ),
    );
  }
}

// --- Cerrada y error -----------------------------------------------------------

class _Cerrada extends ConsumerWidget {
  const _Cerrada({required this.cierre});

  final MesaCierre cierre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(mesaControllerProvider.notifier);
    final (titulo, cuerpo) = switch (cierre) {
      MesaCierre.quitado => (
          MesaTexts.teHanQuitadoTitulo,
          MesaTexts.teHanQuitadoCuerpo,
        ),
      MesaCierre.mesaCerrada => (
          MesaTexts.mesaCerradaTitulo,
          MesaTexts.mesaCerradaCuerpo,
        ),
      MesaCierre.conexionPerdida => (
          MesaTexts.conexionPerdida,
          MesaTexts.noSeEncuentraCuerpo,
        ),
    };
    final puedeReintentar = cierre == MesaCierre.conexionPerdida;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MesaMensaje(
          icono: AppIcon.cancel,
          titulo: titulo,
          cuerpo: cuerpo,
          etiquetaPrincipal: puedeReintentar ? MesaTexts.reintentar : MesaTexts.volver,
          onPrincipal: puedeReintentar
              ? ctrl.reconectar
              : () {
                  ctrl.reiniciar();
                  context.go('/');
                },
          etiquetaSecundaria: puedeReintentar ? MesaTexts.volver : null,
          onSecundaria: puedeReintentar
              ? () {
                  ctrl.reiniciar();
                  context.go('/');
                }
              : null,
        ),
      ],
    );
  }
}

class _ErrorSala extends ConsumerWidget {
  const _ErrorSala({required this.motivo});

  final MesaErrorMotivo motivo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl = ref.read(mesaControllerProvider.notifier);
    final t = mesaTextoDeError(motivo, rol: MesaRol.invitado);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MesaMensaje(
          icono: AppIcon.cancel,
          titulo: t.titulo,
          cuerpo: t.cuerpo,
          etiquetaPrincipal: MesaTexts.volver,
          onPrincipal: () {
            ctrl.reiniciar();
            context.go('/');
          },
        ),
      ],
    );
  }
}
