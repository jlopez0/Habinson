import 'package:material_ui/material_ui.dart';

import 'consequences.dart';

/// Muestra lo que paga cada jugador según el [mode] activo.
///
/// [losses] es `{jugador: fichas perdidas}`. Los jugadores con 0 fichas no se
/// muestran. En Tragos la alternativa del agua siempre está visible.
class ConsequenceBanner extends StatelessWidget {
  const ConsequenceBanner({
    super.key,
    required this.losses,
    required this.mode,
    this.inCup = true,
  });

  /// `false` si esas fichas ya no están en la Copa (p. ej. tras "Nueva noche"): en Puntos
  /// se dice solo la cantidad, sin "en la Copa".
  final bool inCup;

  final Map<String, int> losses;
  final ConsequenceMode mode;

  /// Texto de la cantidad para [loss] (p. ej. "−2 en la Copa", "2 sorbos · o agua").
  static String amountText(ConsequenceLoss loss, {bool inCup = true}) {
    final n = loss.amount;
    switch (loss.mode) {
      case ConsequenceMode.puntos:
        if (!inCup) return n == 1 ? '−1 ficha' : '−$n fichas';
        return '−$n en la Copa';
      case ConsequenceMode.tragos:
        return '${n == 1 ? '1 sorbo' : '$n sorbos'} · o agua';
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (final e in losses.entries) {
      final loss = resolveLoss(e.value, mode);
      if (loss.amount == 0) continue;
      rows.add(_Row(name: e.key, text: amountText(loss, inCup: inCup)));
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: rows,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.name, required this.text});

  final String name;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap: con letra grande o texto largo ("2 sorbos · o agua") el
            // importe baja a la línea siguiente en vez de desbordar.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 2,
              children: [
                Text(name, style: theme.textTheme.titleMedium),
                if (text.isNotEmpty)
                  Text(text, style: theme.textTheme.titleMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
