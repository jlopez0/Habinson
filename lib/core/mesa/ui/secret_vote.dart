// Voto secreto con confirmacion (B7.1, pieza P1 del plan §4): se elige una opcion,
// se confirma y ya no se puede cambiar. El componente solo recoge el voto de este
// movil; el recuento y el desempate son del juego. Nunca muestra votos ajenos.
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../../settings/app_feedback.dart';
import '../mesa_texts.dart';
import 'seat_status.dart' show MesaAsientoPunto, MesaComponentTexts;

class MesaOpcionVoto {
  const MesaOpcionVoto({required this.id, required this.etiqueta, this.color});

  final String id;
  final String etiqueta;

  /// Color del asiento si la opcion es una persona (ARGB).
  final int? color;
}

class MesaSecretVote extends StatefulWidget {
  const MesaSecretVote({
    super.key,
    required this.opciones,
    required this.onVotar,
    this.votoEnviado,
    this.etiquetaConfirmar = MesaComponentTexts.confirmarVoto,
    this.aviso = MesaComponentTexts.votoSecreto,
  });

  /// Lo que se puede votar (el juego ya excluye lo que no toque, p. ej. a uno
  /// mismo).
  final List<MesaOpcionVoto> opciones;

  /// Se llama una sola vez, al confirmar.
  final ValueChanged<String> onVotar;

  /// Id del voto ya registrado para este movil (p. ej. tras reconectar): el
  /// componente sale bloqueado y esperando.
  final String? votoEnviado;

  final String etiquetaConfirmar;
  final String aviso;

  @override
  State<MesaSecretVote> createState() => _MesaSecretVoteState();
}

class _MesaSecretVoteState extends State<MesaSecretVote> {
  String? _elegida;
  bool _confirmado = false;

  bool get _bloqueado => _confirmado || widget.votoEnviado != null;
  String? get _marcada => widget.votoEnviado ?? _elegida;

  @override
  void didUpdateWidget(MesaSecretVote old) {
    super.didUpdateWidget(old);
    if (_elegida != null && !widget.opciones.any((o) => o.id == _elegida)) {
      _elegida = null;
    }
  }

  void _elegir(String id) {
    if (_bloqueado) return;
    AppFeedback.selection();
    setState(() => _elegida = id);
  }

  void _confirmar() {
    final id = _elegida;
    if (_bloqueado || id == null) return;
    AppFeedback.selection();
    setState(() => _confirmado = true);
    widget.onVotar(id);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        _bloqueado ? MesaTexts.hechoEsperando : MesaComponentTexts.elige,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      if (!_bloqueado)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            widget.aviso,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        )
      else
        const SizedBox(height: 8),
      for (final o in widget.opciones)
        _Opcion(
          opcion: o,
          marcada: _marcada == o.id,
          bloqueada: _bloqueado,
          onTap: () => _elegir(o.id),
        ),
      if (!_bloqueado) ...[
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _elegida == null ? null : _confirmar,
          child: Text(widget.etiquetaConfirmar, textAlign: TextAlign.center),
        ),
      ],
    ],
  );
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.opcion,
    required this.marcada,
    required this.bloqueada,
    required this.onTap,
  });

  final MesaOpcionVoto opcion;
  final bool marcada;
  final bool bloqueada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      button: true,
      selected: marcada,
      enabled: !bloqueada,
      inMutuallyExclusiveGroup: true,
      label: opcion.etiqueta,
      excludeSemantics: true,
      onTap: bloqueada ? null : onTap,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: marcada ? AppColors.gold : AppColors.outline,
            width: marcada ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: bloqueada ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                if (opcion.color != null) ...[
                  MesaAsientoPunto(color: opcion.color!),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    opcion.etiqueta,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: bloqueada && !marcada
                          ? AppColors.textMuted
                          : AppColors.text,
                    ),
                  ),
                ),
                if (marcada) ...[
                  const SizedBox(width: 8),
                  AppIcon.check.widget(size: 24),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
