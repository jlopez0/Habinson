import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../game_module.dart';
import 'de_quien_es_store.dart';
import 'ui/de_quien_es_read_screen.dart';
import 'ui/de_quien_es_result_screen.dart';
import 'ui/de_quien_es_setup_screen.dart';
import 'ui/de_quien_es_widgets.dart';
import 'ui/de_quien_es_write_screen.dart';

/// ¿De quién es?: cada uno escribe un secreto sin firma y el grupo adivina quién lo escribió.
/// Se juega pasando el móvil. Los secretos solo viven en memoria durante la partida.
class DeQuienEsModule extends GameModule {
  const DeQuienEsModule();

  @override
  String get id => kDeQuienEsId;
  @override
  String get title => '¿De quién es?';
  @override
  String get subtitle => 'Secretos sin firma';
  @override
  Color get color => deQuienEsColor;

  @override
  bool get scoresCup => true;

  @override
  Widget buildEntry(BuildContext context) => const DeQuienEsSetupScreen();

  @override
  List<RouteBase> get subRoutes => [
    GoRoute(path: 'write', builder: (_, _) => const DeQuienEsWriteScreen()),
    GoRoute(path: 'read', builder: (_, _) => const DeQuienEsReadScreen()),
    GoRoute(path: 'result', builder: (_, _) => const DeQuienEsResultScreen()),
  ];
}
