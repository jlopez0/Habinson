// Piezas comunes de las pantallas de la Mesa (B6.2): titulo de seccion, campo
// de nombre, codigo grande, panel de error y rutas. Todos los textos salen de
// `MesaTexts`.
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../host_core.dart' show kMaxAsientos;
import '../mesa_state.dart';
import '../mesa_texts.dart';
import '../protocol.dart' show kNombreMax, normalizarNombre;

/// Rutas de la Mesa (plan §3.6). B6.3 las registra en `router.dart`.
abstract final class MesaRutas {
  static const entrada = '/mesa';
  static const unirse = '/mesa/unirse';
  static const sala = '/mesa/sala';
  static String juego(String id) => '/mesa/juego/$id';
}

/// Lleva a la sala o a la partida si ya hay mesa. Con cualquier otro estado no
/// hace nada.
void mesaIrSegunEstado(BuildContext context, MesaState s) {
  switch (s) {
    case MesaSala():
      context.go(MesaRutas.sala);
    case MesaEnPartida(:final juego):
      context.go(MesaRutas.juego(juego));
    default:
      break;
  }
}

class MesaSeccion extends StatelessWidget {
  const MesaSeccion(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Semantics(
          header: true,
          child: Text(
            texto.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontSize: 12,
            ),
          ),
        ),
      );
}

/// Texto secundario (ayudas, consejos).
class MesaNota extends StatelessWidget {
  const MesaNota(this.texto, {super.key, this.fontSize = 14});

  final String texto;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          texto,
          style: TextStyle(color: AppColors.textMuted, fontSize: fontSize),
        ),
      );
}

/// Un punto con su icono (pantalla previa y avisos).
class MesaPunto extends StatelessWidget {
  const MesaPunto({super.key, required this.icono, required this.texto});

  final AppIcon icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: icono.widget(size: 24)),
            const SizedBox(width: 12),
            Expanded(child: Text(texto)),
          ],
        ),
      );
}

/// Valida un nombre como lo hara el anfitrion. Devuelve el texto del error o
/// `null` si vale.
String? mesaErrorDeNombre(String crudo) {
  if (crudo.trim().isEmpty) return MesaTexts.escribeUnNombre;
  if (crudo.trim().runes.length > kNombreMax) {
    return MesaTexts.nombreDemasiadoLargo(kNombreMax);
  }
  if (normalizarNombre(crudo, const []) == null) return MesaTexts.escribeUnNombre;
  return null;
}

class MesaCampoNombre extends StatelessWidget {
  const MesaCampoNombre({
    super.key,
    required this.controller,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
  });

  final TextEditingController controller;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        textCapitalization: TextCapitalization.words,
        textInputAction: textInputAction,
        maxLength: kNombreMax,
        buildCounter: (
          context, {
          required currentLength,
          required isFocused,
          required maxLength,
        }) =>
            null,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          labelText: MesaTexts.tuNombre,
          helperText: MesaTexts.tuNombreAyuda,
          helperMaxLines: 2,
          errorText: error,
          errorMaxLines: 2,
        ),
      );
}

/// El codigo de la mesa en un boleto, bien grande. Un lector de pantalla lo
/// deletrea ("K, T, R, 37"). Con letra grande se reduce en vez de cortarse.
class MesaCodigoGrande extends StatelessWidget {
  const MesaCodigoGrande({super.key, required this.codigo});

  final String codigo;

  @override
  Widget build(BuildContext context) => TicketCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              MesaTexts.codigoTitulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.background,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              label: '${MesaTexts.codigoTitulo}: ${MesaTexts.codigoLeido(codigo)}',
              excludeSemantics: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  codigo,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 56,
                    letterSpacing: 4,
                    color: AppColors.background,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Titulo y cuerpo de un error de la Mesa.
({String titulo, String cuerpo}) mesaTextoDeError(
  MesaErrorMotivo motivo, {
  required MesaRol rol,
}) =>
    switch (motivo) {
      MesaErrorMotivo.sinWifi => (
          titulo: MesaTexts.sinWifiTitulo,
          cuerpo: rol == MesaRol.anfitrion
              ? MesaTexts.sinWifiAnfitrion
              : MesaTexts.sinWifiInvitado,
        ),
      MesaErrorMotivo.permisoRedLocal => (
          titulo: MesaTexts.permisoRedLocalTitulo,
          cuerpo: MesaTexts.permisoRedLocalCuerpo,
        ),
      MesaErrorMotivo.noSePudoAbrir || MesaErrorMotivo.otro => (
          titulo: MesaTexts.noSePudoAbrirTitulo,
          cuerpo: MesaTexts.noSePudoAbrirCuerpo,
        ),
      MesaErrorMotivo.codigoNoValido => (
          titulo: MesaTexts.noSeEncuentraTitulo,
          cuerpo: MesaTexts.codigoFormato,
        ),
      MesaErrorMotivo.noSeEncuentra => (
          titulo: MesaTexts.noSeEncuentraTitulo,
          cuerpo: MesaTexts.noSeEncuentraCuerpo,
        ),
      MesaErrorMotivo.codigoEquivocado => (
          titulo: MesaTexts.codigoEquivocadoTitulo,
          cuerpo: MesaTexts.codigoEquivocadoCuerpo,
        ),
      MesaErrorMotivo.demasiadosIntentos => (
          titulo: MesaTexts.demasiadosIntentosTitulo,
          cuerpo: MesaTexts.demasiadosIntentosCuerpo(30),
        ),
      MesaErrorMotivo.mesaLlena => (
          titulo: MesaTexts.mesaLlenaTitulo,
          cuerpo: MesaTexts.mesaLlenaCuerpo(kMaxAsientos),
        ),
      MesaErrorMotivo.enPartida => (
          titulo: MesaTexts.enPartidaTitulo,
          cuerpo: MesaTexts.enPartidaCuerpo,
        ),
      MesaErrorMotivo.version => (
          titulo: MesaTexts.actualizaTitulo,
          cuerpo: MesaTexts.actualizaCuerpo,
        ),
    };

/// Mensaje con icono, titulo, cuerpo y hasta dos botones. Sirve para errores y
/// para "la mesa se ha cerrado".
class MesaMensaje extends StatelessWidget {
  const MesaMensaje({
    super.key,
    required this.icono,
    required this.titulo,
    required this.cuerpo,
    this.etiquetaPrincipal,
    this.onPrincipal,
    this.etiquetaSecundaria,
    this.onSecundaria,
  });

  final AppIcon icono;
  final String titulo;
  final String cuerpo;
  final String? etiquetaPrincipal;
  final VoidCallback? onPrincipal;
  final String? etiquetaSecundaria;
  final VoidCallback? onSecundaria;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: ExcludeSemantics(child: icono.widget(size: 44))),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                cuerpo,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
              if (etiquetaPrincipal != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onPrincipal,
                  child: Text(etiquetaPrincipal!, textAlign: TextAlign.center),
                ),
              ],
              if (etiquetaSecundaria != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: onSecundaria,
                  child: Text(etiquetaSecundaria!, textAlign: TextAlign.center),
                ),
              ],
            ],
          ),
        ),
      );
}

/// Espera con texto ("Abriendo la mesa...", "Buscando la mesa...").
class MesaEspera extends StatelessWidget {
  const MesaEspera(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Semantics(
              liveRegion: true,
              child: Text(texto, textAlign: TextAlign.center),
            ),
          ],
        ),
      );
}
