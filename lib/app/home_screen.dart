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
                    for (final fam in _familias) ...[
                      if (games.any((g) => fam.ids.contains(g.id))) ...[
                        _FamilyHeader(fam),
                        for (final g in games.where(
                          (g) => fam.ids.contains(g.id),
                        )) ...[const SizedBox(height: 12), _GameTile(g)],
                        const SizedBox(height: 20),
                      ],
                    ],
                    // Una sola entrada a la Mesa, tras los juegos; solo con `MESA=true`.
                    if (mesaEnabled) ...[
                      _Entrance(index: 1, child: const _MesaTile()),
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
                  const fixed =
                      30 + 12 + 24 + _avatarGap; // icono, aire, flecha y aire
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

/// Familias del menú: juegos parecidos juntos, con el color de su familia (D37).
class _Familia {
  const _Familia(this.nombre, this.color, this.ids);
  final String nombre;
  final Color color;
  final List<String> ids;
}

const _familias = [
  _Familia('Mesa de juego', AppColors.gameMostaza, ['carrera', 'infiltrado']),
  _Familia('Charla y confesiones', AppColors.gameGranate, [
    'quien-es-mas-probable',
    'yo-nunca',
    'de-quien-es',
    'que-preferirias',
  ]),
  _Familia('Cabeza y palabras', AppColors.gameAzul, [
    'abecedario',
    'trivia',
    'geografia',
    'cifras',
  ]),
];

class _FamilyHeader extends StatelessWidget {
  const _FamilyHeader(this.fam);

  final _Familia fam;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: LayoutBuilder(
        builder: (context, c) => Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: c.maxWidth - 36),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: fam.color,
                ),
                child: Text(
                  fam.nombre.toUpperCase(),
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    letterSpacing: 0.5,
                    color: onGameColor(fam.color),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Divider(height: 1, color: AppColors.outline)),
          ],
        ),
      ),
    );
  }
}

/// Cartel de un juego: tarjeta neutra con el icono en el color de su familia y
/// una flecha del mismo color.
class _GameTile extends StatelessWidget {
  const _GameTile(this.game);

  final GameModule game;

  @override
  Widget build(BuildContext context) {
    final accent = gameAccent(game.color);
    return Material(
      color: AppColors.surface,
      shape: _cardShape(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          AppFeedback.selection();
          playSound(AppSound.tap);
          context.push(game.path);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 80),
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: game.color,
                ),
                child: ExcludeSemantics(
                  child: GameIcon(
                    game.id,
                    size: 32,
                    mono: onGameColor(game.color),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: const TextStyle(
                        fontFamily: AppFonts.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 19,
                        height: 1.15,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      game.subtitle,
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: AppIcon.chevronRight.widget(size: 22, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
