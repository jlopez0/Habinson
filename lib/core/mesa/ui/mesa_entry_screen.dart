// Pantalla previa de la Mesa (B6.2): que viaja, sin internet, tu nombre y los
// dos caminos: abrir una mesa o unirse con un codigo. Ruta `/mesa` (B6.3).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../consequences/consequences.dart';
import '../../settings/app_feedback.dart';
import '../../settings/settings_controller.dart';
import '../mesa_controller.dart';
import '../mesa_state.dart';
import '../mesa_texts.dart';
import 'mesa_juegos.dart';
import 'mesa_widgets.dart';

/// Modo con el que se abre la mesa: el de los ajustes. Sorbos solo cuenta con
/// +18 confirmado; si no, es Fichas (como en el resto de juegos).
final mesaModoProvider = Provider<ConsequenceMode>((ref) {
  final s = ref.watch(settingsProvider);
  if (s.consequenceMode == ConsequenceMode.sorbos && !s.adultConfirmed) {
    return ConsequenceMode.puntos;
  }
  return s.consequenceMode;
});

class MesaEntryScreen extends ConsumerStatefulWidget {
  const MesaEntryScreen({super.key});

  @override
  ConsumerState<MesaEntryScreen> createState() => _MesaEntryScreenState();
}

class _MesaEntryScreenState extends ConsumerState<MesaEntryScreen> {
  late final TextEditingController _nombre;
  String? _errorNombre;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(
      text: ref.read(mesaControllerProvider.notifier).nombreGuardado() ?? '',
    );
    // Si ya hay mesa (se vuelve a esta pantalla), a la sala o a la partida.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) mesaIrSegunEstado(context, ref.read(mesaControllerProvider));
    });
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _abrir() async {
    final error = mesaErrorDeNombre(_nombre.text);
    if (error != null) {
      setState(() => _errorNombre = error);
      return;
    }
    AppFeedback.selection();
    FocusScope.of(context).unfocus();
    await ref.read(mesaControllerProvider.notifier).abrir(
          nombre: _nombre.text,
          modo: ref.read(mesaModoProvider),
          juegos: mesaJuegosInstalados(ref.read(mesaJuegosProvider)),
        );
  }

  void _unirme() {
    AppFeedback.selection();
    context.push(MesaRutas.unirse);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MesaState>(mesaControllerProvider, (_, s) {
      mesaIrSegunEstado(context, s);
    });
    final estado = ref.watch(mesaControllerProvider);
    final abriendo = estado is MesaCreando && estado.rol == MesaRol.anfitrion;
    final ctrl = ref.read(mesaControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const AppTitle(MesaTexts.entradaTitulo)),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: const Text(
                        MesaTexts.previaTitulo,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < MesaTexts.previaPuntos.length; i++)
                      MesaPunto(
                        icono: _iconosPrevia[i % _iconosPrevia.length],
                        texto: MesaTexts.previaPuntos[i],
                      ),
                  ],
                ),
              ),
            ),
            if (estado is MesaError) ...[
              const SizedBox(height: 16),
              _Error(estado: estado, onReintentar: ctrl.reiniciar),
            ] else ...[
              const MesaSeccion(MesaTexts.tuNombre),
              MesaCampoNombre(
                controller: _nombre,
                error: _errorNombre,
                onChanged: (_) {
                  if (_errorNombre != null) setState(() => _errorNombre = null);
                },
                onSubmitted: (_) => _abrir(),
              ),
              const SizedBox(height: 20),
              if (abriendo)
                const MesaEspera(MesaTexts.abriendoMesa)
              else ...[
                FilledButton(
                  onPressed: _abrir,
                  child: const Text(
                    MesaTexts.abrirMesa,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _unirme,
                  child: const Text(
                    MesaTexts.unirmeConCodigo,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

const _iconosPrevia = [
  AppIcon.deviceMobile,
  AppIcon.info,
  AppIcon.privacy,
  AppIcon.coins,
];

class _Error extends StatelessWidget {
  const _Error({required this.estado, required this.onReintentar});

  final MesaError estado;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final t = mesaTextoDeError(estado.motivo, rol: MesaRol.anfitrion);
    return MesaMensaje(
      icono: AppIcon.cancel,
      titulo: t.titulo,
      cuerpo: t.cuerpo,
      etiquetaPrincipal: MesaTexts.reintentar,
      onPrincipal: onReintentar,
      etiquetaSecundaria: MesaTexts.volver,
      onSecundaria: () => context.go('/'),
    );
  }
}
