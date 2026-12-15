import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/consequences/consequences.dart';
import '../core/consequences/cup_flag.dart';
import '../core/mesa/mesa_flag.dart';
import '../core/mesa/ui/mesa_entry_screen.dart';
import '../core/mesa/ui/mesa_join_screen.dart';
import '../core/mesa/ui/mesa_lobby_screen.dart';
import '../core/players/players_screen.dart';
import '../core/settings/onboarding_controller.dart';
import '../core/settings/settings_controller.dart';
import '../games/game_module.dart';
import '../games/registry.dart';
import 'credits_screen.dart';
import 'cup_screen.dart';
import 'home_screen.dart';
import 'mesa_game_screen.dart';
import 'settings_screen.dart';
import 'welcome_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Cualquier cambio de bienvenida o de modo de consecuencias reevalúa las redirecciones.
  final refresh = ValueNotifier<int>(0);
  ref.listen<bool>(onboardingProvider, (_, _) => refresh.value++);
  ref.listen<ConsequenceMode>(
    settingsProvider.select((s) => s.consequenceMode),
    (_, _) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);
  return buildRouter(
    isWelcomeSeen: () => ref.read(onboardingProvider),
    consequenceMode: () => ref.read(settingsProvider).consequenceMode,
    cupEnabled: () => ref.read(cupEnabledProvider),
    mesaEnabled: () => ref.read(mesaEnabledProvider),
    refresh: refresh,
  );
});

/// Todas las rutas cuelgan de `/`, así `context.go()` siempre deja el menú debajo.
/// La bienvenida +18 (`/welcome`) se fuerza hasta que se ha visto una vez. Un juego que no
/// se ofrece con el modo actual redirige a `/` en su ruta y subrutas.
GoRouter buildRouter({
  required bool Function() isWelcomeSeen,
  ConsequenceMode Function()? consequenceMode,
  bool Function()? cupEnabled,
  bool Function()? mesaEnabled,
  Listenable? refresh,
  List<GameModule> modules = gameModules,
}) {
  return GoRouter(
    refreshListenable: refresh,
    redirect: (_, state) {
      final seen = isWelcomeSeen();
      final location = state.matchedLocation;
      final atWelcome = location == '/welcome';
      if (!seen && !atWelcome) return '/welcome';
      if (seen && atWelcome) return '/';
      // La Copa está oculta (D26): su ruta no se abre ni por enlace directo.
      final inCup = location == '/copa' || location.startsWith('/copa/');
      if (inCup && !(cupEnabled?.call() ?? kCupEnabled)) return '/';
      // La Mesa apagada (D29, `MESA=false`): sus rutas no existen ni por enlace directo.
      final inMesa = location == '/mesa' || location.startsWith('/mesa/');
      if (inMesa && !(mesaEnabled?.call() ?? kMesaEnabled)) return '/';
      final mode = consequenceMode?.call() ?? ConsequenceMode.puntos;
      for (final g in modules) {
        final inside = location == g.path || location.startsWith('${g.path}/');
        if (inside && !g.availableIn(mode)) return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: '/',
        builder: (_, _) => const HomeScreen(),
        routes: [
          GoRoute(path: 'players', builder: (_, _) => const PlayersScreen()),
          GoRoute(path: 'copa', builder: (_, _) => const CupScreen()),
          // La Mesa (varios móviles). `sala` y `juego/:id` cuelgan de `/` y no de `/mesa`
          // para que `context.go` no deje la pantalla de entrada debajo.
          GoRoute(
            path: 'mesa',
            builder: (_, _) => const MesaEntryScreen(),
            routes: [
              GoRoute(path: 'unirse', builder: (_, _) => const MesaJoinScreen()),
            ],
          ),
          GoRoute(path: 'mesa/sala', builder: (_, _) => const MesaLobbyScreen()),
          GoRoute(
            path: 'mesa/juego/:id',
            builder: (_, state) =>
                MesaGameScreen(gameId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'settings',
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(
                path: 'credits',
                builder: (_, _) => const CreditsScreen(),
              ),
            ],
          ),
          for (final game in modules)
            GoRoute(
              path: game.path.substring(1),
              builder: (context, _) => game.buildEntry(context),
              routes: game.subRoutes,
            ),
        ],
      ),
    ],
  );
}
