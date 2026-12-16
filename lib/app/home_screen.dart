import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/audio/app_sound.dart';
import '../core/consequences/consequence_mode_selector.dart';
import '../core/consequences/cup_flag.dart';
import '../core/mesa/mesa_flag.dart';
import '../core/mesa/mesa_texts.dart';
import '../core/mesa/ui/mesa_widgets.dart' show MesaRutas;
import '../core/players/player.dart';
import '../core/players/player_widgets.dart';
import '../core/players/players_controller.dart';
import '../core/settings/app_feedback.dart';
import '../core/settings/settings_controller.dart';
import '../games/game_module.dart';
import '../games/registry.dart';
import 'app_icons.dart';
import 'app_info.dart';
import 'mascot.dart';
import 'theme.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final players = ref.watch(playersProvider);
    final mesaEnabled = ref.watch(mesaEnabledProvider);
    final games = gamesFor(
      ref.watch(settingsProvider.select((s) => s.consequenceMode)),
    );
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Jockey(size: 64),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // La marca nunca desborda: se reduce con letra grande.
                          Semantics(
                            header: true,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                kAppName,
                                style: TextStyle(
                                  fontFamily: AppFonts.display,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 34,
                                  height: 1.1,
                                  color: AppColors.gold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                          const Text(
                            'Se abre la noche',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Entrada discreta a la Copa (oculta con `cupEnabledProvider` apagado, D26).
                    if (ref.watch(cupEnabledProvider))
                      IconButton(
                        tooltip: 'Copa de la noche',
                        icon: AppIcon.trophy.widget(),
                        onPressed: () => context.push('/copa'),
                      ),
                    IconButton(
                      tooltip: 'Ajustes',
                      icon: AppIcon.settings.widget(),
                      onPressed: () => context.push('/settings'),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              sliver: SliverToBoxAdapter(
                child: _Entrance(
                  index: 0,
                  child: _StableCard(players: players),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
              sliver: SliverToBoxAdapter(
                // Tragos solo sale aquí si ya se confirmó la edad (+18).
                child: ConsequenceModeSelector(
                  alwaysOfferSorbos: false,
                  compact: true,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    for (var i = 0; i < games.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _Entrance(
                        index: i + 1,
                        child: _GameTile(games[i], number: i + 1),
                      ),
                    ],
                    // Una sola entrada a la Mesa, tras los juegos; solo con `MESA=true`.
                    if (mesaEnabled) ...[
                      if (games.isNotEmpty) const SizedBox(height: 14),
                      _Entrance(
                        index: games.length + 1,
                        child: const _MesaTile(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Entrada escalonada: las tarjetas posteriores tardan un poco más en
/// asentarse. Sin animación si el sistema las desactiva.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + 70 * index.clamp(0, 8)),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

/// Tarjeta de las pantallas de inicio: radio 22 y sin borde (D36).
ShapeBorder _cardShape([double radius = 22]) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

/// Aire entre el texto de la cuadra y sus avatares.
const double _avatarGap = 8;

/// La cuadra: el grupo de jugadores guardado.
class _StableCard extends StatelessWidget {
  const _StableCard({required this.players});

  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    final empty = players.isEmpty;
    return Material(
      color: AppColors.surface,
      shape: _cardShape(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          AppFeedback.selection();
          context.push('/players');
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const labelStyle = TextStyle(fontWeight: FontWeight.w700);
                // Avatares solo los que caben sin apretar el texto: con letra grande o
                // pantalla estrecha salen menos (o ninguno) y el texto no se parte.
                var avatars = 0;
                if (!empty) {
                  final label = TextPainter(
                    text: TextSpan(
                      text: playersLabel(players.length),
                      style: DefaultTextStyle.of(
                        context,
                      ).style.merge(labelStyle),
                    ),
                    textDirection: TextDirection.ltr,
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout();
                  const fixed = 30 + 12 + 24 + _avatarGap; // icono, aire, flecha y aire
                  final free = constraints.maxWidth - fixed - label.width;
                  avatars = (free / (28 + 4)).floor().clamp(0, 5);
                  label.dispose();
                }
                return Row(
                  children: [
                    // Un grupo de personas, no otro caballo: la cabecera ya
                    // lleva el Jockey y dos tan juntos chocaban.
                    AppIcon.users.widget(size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: empty
                          ? const Text(
                              'Forma la cuadra',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            )
                          : Text(
                              playersLabel(players.length),
                              style: labelStyle,
                            ),
                    ),
                    if (avatars > 0) const SizedBox(width: _avatarGap),
                    for (final p in players.take(avatars))
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: PlayerAvatar(p, size: 28),
                      ),
                    AppIcon.chevronRight.widget(color: AppColors.textMuted),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrada a la Mesa (varios móviles): "Cada uno con su móvil".
class _MesaTile extends StatelessWidget {
  const _MesaTile();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: _cardShape(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          AppFeedback.selection();
          playSound(AppSound.tap);
          context.push(MesaRutas.entrada);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.gold.withValues(alpha: 0.12),
                  ),
                  child: ExcludeSemantics(
                    child: AppIcon.deviceMobile.widget(size: 30),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        MesaTexts.entradaTitulo,
                        style: TextStyle(
                          fontFamily: AppFonts.display,
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          height: 1.15,
                          color: AppColors.text,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        MesaTexts.entradaSubtitulo,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AppIcon.chevronRight.widget(color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cartel de un juego: tarjeta rellena con el color del juego, icono y texto
/// en el color de contraste, y el número de carrera en una píldora oscura.
class _GameTile extends StatelessWidget {
  const _GameTile(this.game, {required this.number});

  final GameModule game;
  final int number;

  @override
  Widget build(BuildContext context) {
    final fg = onGameColor(game.color);
    return Material(
      color: game.color,
      shape: _cardShape(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          AppFeedback.selection();
          playSound(AppSound.tap);
          context.push(game.path);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x33000000),
                ),
                child: ExcludeSemantics(
                  child: GameIcon(game.id, size: 34, mono: fg),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: TextStyle(
                        fontFamily: AppFonts.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        height: 1.15,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(game.subtitle, style: TextStyle(color: fg)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  alignment: Alignment.center,
                  decoration: const ShapeDecoration(
                    shape: StadiumBorder(),
                    color: Color(0x33000000),
                  ),
                  child: Text(
                    '$number',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontWeight: FontWeight.w700,
                      fontSize: 22,
                      color: fg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
