// Respuestas ocultas con revelado simultaneo (B7.1, pieza P1 del plan §4): hasta
// el revelado cada asiento solo muestra "Ya respondió" y nunca su valor; al
// revelar, todos los valores aparecen a la vez. Sin logica de juego: el juego
// decide el orden, el texto del valor y la nota ("a 12 de la cifra").
//
// El valor de otro asiento no se pinta nunca antes del revelado, aunque se pase
// (es una red de seguridad: la vista de asiento ya no debe traerlo, plan §3.3).
// El valor propio si se ve antes, como "Tu respuesta".
import 'package:material_ui/material_ui.dart';

import '../../../app/app_icons.dart';
import '../../../app/theme.dart';
import '../mesa_texts.dart';
import 'mesa_widgets.dart' show MesaSeccion;
import 'seat_status.dart';

class MesaRespuestaOculta {
  const MesaRespuestaOculta({
    required this.id,
    required this.nombre,
    required this.color,
    required this.respondio,
    this.valor,
    this.nota,
    this.esMio = false,
    this.destacada = false,
  });

  final String id;
  final String nombre;
  final int color;
  final bool respondio;

  /// Ya formateado por el juego. Solo se muestra tras el revelado (o si es mio).
  final String? valor;

  /// Linea de apoyo bajo el valor, solo tras el revelado.
  final String? nota;
  final bool esMio;

  /// Resalta la fila al revelar (p. ej. quien acerto mas).
  final bool destacada;
}

class MesaHiddenAnswers extends StatelessWidget {
  const MesaHiddenAnswers({
    super.key,
    required this.respuestas,
    required this.revelado,
    this.titulo = MesaComponentTexts.respuestas,
    this.etiquetaRespondio = MesaComponentTexts.yaRespondio,
  });

  /// En el orden en que se muestran (tras revelar, el que decida el juego).
  final List<MesaRespuestaOculta> respuestas;

  /// `false` hasta que el anfitrion revela: todos los valores salen a la vez.
  final bool revelado;

  final String titulo;
  final String etiquetaRespondio;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (titulo.isNotEmpty) MesaSeccion(titulo),
      for (final r in respuestas)
        _Fila(
          respuesta: r,
          revelado: revelado,
          etiquetaRespondio: etiquetaRespondio,
        ),
    ],
  );
}

class _Fila extends StatelessWidget {
  const _Fila({
    required this.respuesta,
    required this.revelado,
    required this.etiquetaRespondio,
  });

  final MesaRespuestaOculta respuesta;
  final bool revelado;
  final String etiquetaRespondio;

  @override
  Widget build(BuildContext context) {
    final r = respuesta;
    final valorVisible = revelado ? r.valor : (r.esMio ? r.valor : null);
    final nota = revelado ? r.nota : null;
    final nombre = r.esMio ? '${r.nombre} · ${MesaTexts.tu}' : r.nombre;

    // Lo que hay bajo el nombre.
    final String estado;
    final Color colorEstado;
    if (revelado) {
      estado = r.valor == null ? MesaComponentTexts.noRespondio : '';
      colorEstado = AppColors.textMuted;
    } else if (r.respondio) {
      estado = etiquetaRespondio;
      colorEstado = AppColors.success;
    } else {
      estado = MesaComponentTexts.esperando;
      colorEstado = AppColors.textMuted;
    }

    final lectura = [
      nombre,
      if (revelado && r.valor != null) r.valor!,
      if (estado.isNotEmpty) estado,
      if (!revelado && r.esMio && r.valor != null)
        MesaComponentTexts.tuRespuesta(r.valor!),
      ?nota,
    ].join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        shape: r.destacada && revelado
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.gold, width: 2),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Semantics(
            container: true,
            label: lectura,
            excludeSemantics: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: MesaAsientoPunto(color: r.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (estado.isNotEmpty)
                        Text(
                          estado,
                          style: TextStyle(fontSize: 13, color: colorEstado),
                        ),
                      if (!revelado && r.esMio && valorVisible != null)
                        Text(
                          MesaComponentTexts.tuRespuesta(valorVisible),
                          style: const TextStyle(fontSize: 14),
                        ),
                      if (revelado && valorVisible != null)
                        Text(
                          valorVisible,
                          style: const TextStyle(
                            fontFamily: AppFonts.display,
                            fontWeight: FontWeight.w700,
                            fontSize: 22,
                            color: AppColors.gold,
                          ),
                        ),
                      if (nota != null)
                        Text(
                          nota,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!revelado && r.respondio)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: AppIcon.checkCircle.widget(size: 24),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
