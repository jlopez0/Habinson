// Unirse a una mesa (B6.2): codigo tipo KTR-37, tu nombre y, en modo avanzado,
// la IP (con puerto si hace falta). Ruta `/mesa/unirse` (B6.3).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../settings/app_feedback.dart';
import '../mesa_controller.dart';
import '../mesa_state.dart';
import '../mesa_texts.dart';
import '../net_info.dart';
import '../room_code.dart';
import 'mesa_juegos.dart';
import 'mesa_widgets.dart';

class MesaJoinScreen extends ConsumerStatefulWidget {
  const MesaJoinScreen({super.key});

  @override
  ConsumerState<MesaJoinScreen> createState() => _MesaJoinScreenState();
}

class _MesaJoinScreenState extends ConsumerState<MesaJoinScreen> {
  late final TextEditingController _codigo;
  late final TextEditingController _nombre;
  final _ip = TextEditingController();
  bool _avanzado = false;
  String? _errorCodigo;
  String? _errorNombre;
  String? _errorIp;

  @override
  void initState() {
    super.initState();
    _codigo = TextEditingController();
    _nombre = TextEditingController(
      text: ref.read(mesaControllerProvider.notifier).nombreGuardado() ?? '',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) mesaIrSegunEstado(context, ref.read(mesaControllerProvider));
    });
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _ip.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final codigoOk = RoomCode.parse(_codigo.text) != null;
    final errorNombre = mesaErrorDeNombre(_nombre.text);
    final ipTexto = _ip.text.trim();
    final ipOk = !_avanzado || ipTexto.isEmpty || leerDireccionTecleada(ipTexto) != null;
    setState(() {
      _errorCodigo = codigoOk ? null : MesaTexts.codigoFormato;
      _errorNombre = errorNombre;
      _errorIp = ipOk ? null : MesaTexts.ipNoValida;
    });
    if (!codigoOk || errorNombre != null || !ipOk) return;
    AppFeedback.selection();
    FocusScope.of(context).unfocus();
    await ref.read(mesaControllerProvider.notifier).unirse(
          codigo: _codigo.text,
          nombre: _nombre.text,
          juegos: mesaJuegosInstalados(ref.read(mesaJuegosProvider)),
          ip: _avanzado && ipTexto.isNotEmpty ? ipTexto : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MesaState>(mesaControllerProvider, (_, s) {
      mesaIrSegunEstado(context, s);
    });
    final estado = ref.watch(mesaControllerProvider);
    final buscando = estado is MesaCreando && estado.rol == MesaRol.invitado;

    return Scaffold(
      appBar: AppBar(title: const AppTitle(MesaTexts.unirmeTitulo)),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            if (estado is MesaError) ...[
              _Error(estado: estado),
              const SizedBox(height: 8),
            ],
            const MesaSeccion(MesaTexts.codigoCampo),
            TextField(
              controller: _codigo,
              enabled: !buscando,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 8,
              buildCounter: (
                context, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) =>
                  null,
              onChanged: (_) {
                if (_errorCodigo != null) setState(() => _errorCodigo = null);
              },
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              style: const TextStyle(
                fontFamily: AppFonts.display,
                fontWeight: FontWeight.w700,
                fontSize: 28,
                letterSpacing: 3,
              ),
              decoration: InputDecoration(
                labelText: MesaTexts.codigoCampo,
                hintText: MesaTexts.codigoEjemplo,
                helperText: MesaTexts.codigoAyuda,
                helperMaxLines: 2,
                errorText: _errorCodigo,
                errorMaxLines: 2,
              ),
            ),
            const MesaSeccion(MesaTexts.tuNombre),
            MesaCampoNombre(
              controller: _nombre,
              error: _errorNombre,
              textInputAction: _avanzado ? TextInputAction.next : TextInputAction.done,
              onChanged: (_) {
                if (_errorNombre != null) setState(() => _errorNombre = null);
              },
              onSubmitted: (_) {
                if (!_avanzado) _entrar();
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: buscando
                    ? null
                    : () => setState(() => _avanzado = !_avanzado),
                child: Text(MesaTexts.escribirIp, textAlign: TextAlign.start),
              ),
            ),
            if (_avanzado) ...[
              TextField(
                controller: _ip,
                enabled: !buscando,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) {
                  if (_errorIp != null) setState(() => _errorIp = null);
                },
                onSubmitted: (_) => _entrar(),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  labelText: MesaTexts.ipCampo,
                  hintText: '192.168.1.37',
                  helperText: MesaTexts.ipAyuda,
                  helperMaxLines: 3,
                  errorText: _errorIp,
                  errorMaxLines: 2,
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (buscando)
              const MesaEspera(MesaTexts.buscandoMesa)
            else
              FilledButton(
                onPressed: _entrar,
                child: const Text(MesaTexts.entrar, textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
  }
}

class _Error extends ConsumerWidget {
  const _Error({required this.estado});

  final MesaError estado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = mesaTextoDeError(estado.motivo, rol: MesaRol.invitado);
    return MesaMensaje(
      icono: AppIcon.cancel,
      titulo: t.titulo,
      cuerpo: t.cuerpo,
      etiquetaPrincipal: MesaTexts.reintentar,
      onPrincipal: ref.read(mesaControllerProvider.notifier).reiniciar,
      etiquetaSecundaria: MesaTexts.volver,
      onSecundaria: () {
        ref.read(mesaControllerProvider.notifier).reiniciar();
        context.go(MesaRutas.entrada);
      },
    );
  }
}
