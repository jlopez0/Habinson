import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../../core/consequences/consequence_banner.dart';
import '../../../core/consequences/consequences.dart';
import '../../../core/consequences/retos_filter.dart';
import '../../../core/content/prompts.dart';
import '../../../core/players/player.dart';
import '../../../core/players/player_widgets.dart';
import '../../../core/settings/settings_controller.dart';
import '../../prompt_deck/game_colors.dart';
import '../cifras_data.dart';
import '../cifras_store.dart';
import '../cifras_texts.dart';

/// Color del juego (provisional hasta A3.4).
const cifrasColor = Color(0xFFD98BC4);

/// Pregunta antes de abandonar una partida en curso. Devuelve `true` si se sale.
Future<bool> confirmLeaveCifras(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(CifrasTexts.salirTitulo),
      content: const Text(CifrasTexts.salirCuerpo),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text(CifrasTexts.seguir),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text(CifrasTexts.salir),
        ),
      ],
    ),
  );
  return leave == true;
}

/// Envuelve una pantalla de partida: atrás (también el predictivo) pide
/// confirmación y, si se acepta, olvida la partida y vuelve al menú.
class CifrasLeaveGuard extends ConsumerWidget {
  const CifrasLeaveGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (await confirmLeaveCifras(context) && context.mounted) {
        ref.read(cifrasPartidaProvider.notifier).salir();
        context.go('/');
      }
    },
    child: child,
  );
}

/// Estado vacío cuando no hay partida (p. ej. tras reabrir la app).
class CifrasNoPartida extends StatelessWidget {
  const CifrasNoPartida({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const AppTitle(CifrasTexts.titulo)),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon.target.widget(size: 56),
              const SizedBox(height: 12),
              const Text(
                CifrasTexts.sinPartida,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go('/game/$kCifrasId'),
                child: const Text(CifrasTexts.prepararPartida),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// La carta de la ronda: categoría, "Dato de {fecha}" (o "Dato estable") y pregunta. Nunca lleva
/// el valor.
class CifraCarta extends StatelessWidget {
  const CifraCarta({
    super.key,
    required this.categoria,
    required this.pregunta,
    required this.fechaDato,
    this.estable = false,
  });

  final String categoria;
  final String pregunta;
  final String fechaDato;
  final bool estable;

  @override
  Widget build(BuildContext context) {
    return TicketCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(
                categoria.toUpperCase(),
                style: const TextStyle(
                  color: GameColors.inkMuted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  fontSize: 12,
                ),
              ),
              Text(
                estable ? CifrasTexts.datoEstable : CifrasTexts.datoDe(fechaDato),
                style: const TextStyle(
                  color: GameColors.inkMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            pregunta,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: GameColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 22,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

/// Recuadro con una etiqueta pequeña y una cifra grande (referencia, valor
/// real, cifra del Sabio...).
class CifraRecuadro extends StatelessWidget {
  const CifraRecuadro({
    super.key,
    required this.etiqueta,
    required this.cifra,
    this.destacado = false,
    this.pie,
  });

  final String etiqueta;
  final String cifra;
  final bool destacado;
  final String? pie;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: destacado ? AppColors.gold : AppColors.outline,
          width: destacado ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            etiqueta.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: GameColors.mutedText,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            cifra,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 24,
              height: 1.2,
              color: destacado ? AppColors.gold : AppColors.text,
            ),
          ),
          if (pie != null) ...[
            const SizedBox(height: 6),
            Text(
              pie!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: GameColors.mutedText, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// Un jugador (avatar y nombre) en una línea.
class CifrasJugadorLinea extends StatelessWidget {
  const CifrasJugadorLinea(this.player, {super.key});

  final Player player;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      PlayerAvatar(player, size: 32),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          player.name,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: player.color,
          ),
        ),
      ),
    ],
  );
}

/// Cabecera de sección en mayúsculas pequeñas.
class CifrasSeccion extends StatelessWidget {
  const CifrasSeccion(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: GameColors.mutedText,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        fontSize: 12,
      ),
    ),
  );
}

/// Qué ha pasado en la ronda según el modo: quién suma (solo en Fichas con
/// números) y a quién le toca, con `ConsequenceBanner`. [deltas] es
/// `jugador → fichas`; lo negativo es lo que toca.
class CifrasConsecuencias extends ConsumerWidget {
  const CifrasConsecuencias({
    super.key,
    required this.deltas,
    required this.modo,
    required this.nombre,
    this.retoOffset = 0,
  });

  final Map<String, int> deltas;
  final ConsequenceMode modo;
  final String Function(String id) nombre;
  final int retoOffset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adult = ref.watch(settingsProvider.select((s) => s.adultConfirmed));
    final retosPrompts = ref
        .watch(promptsProvider('assets/content/es/retos.json'))
        .asData
        ?.value;
    final retoPools = RetoPools.fromPrompts(retosPrompts, adultConfirmed: adult);
    final porNombre = {for (final e in deltas.entries) nombre(e.key): e.value};
    final gana = CifrasTexts.gananLinea(modo, porNombre);
    final losses = {
      for (final e in porNombre.entries)
        if (e.value < 0) e.key: -e.value,
    };
    const muted = TextStyle(color: GameColors.mutedText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (gana.isNotEmpty) Text(gana, style: muted),
        if (losses.isEmpty)
          Text(CifrasTexts.nadiePaga(modo), style: muted)
        else ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(
              CifrasTexts.pagan(modo),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          ConsequenceBanner(
            losses: losses,
            mode: modo,
            retoPools: retoPools,
            retoOffset: retoOffset,
            inCup: false,
          ),
        ],
      ],
    );
  }
}

/// "123 habitantes (123 mil)" para una carta ya con su valor.
String cifraDeItem(CifraItem item, double valor, {bool abreviar = true}) =>
    CifrasTexts.cifraConUnidad(
      valor,
      unidad: item.unidad,
      decimales: item.decimales,
      escala: item.escala,
      abreviar: abreviar,
    );
