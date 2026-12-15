import 'package:material_ui/material_ui.dart';

import 'consequence_texts.dart';
import 'consequences.dart';

/// Muestra lo que le toca a cada jugador según el [mode] activo.
///
/// [losses] es `{jugador: puntos o tragos perdidos}`. Los jugadores con 0 no se
/// muestran. En Tragos la alternativa del agua siempre está visible y, si alguien
/// llega a [kPauseThreshold] tragos en la ronda, sale un aviso de pausa que no bloquea
/// (una sola vez por ronda y persona; [roundKey] identifica la ronda).
class ConsequenceBanner extends StatefulWidget {
  const ConsequenceBanner({
    super.key,
    required this.losses,
    required this.mode,
    this.inCup = true,
    this.roundKey,
  });

  /// `false` si esos puntos ya no están en la Copa (p. ej. tras "Nueva noche"): en Puntos
  /// se dice solo la cantidad, sin "en la Copa".
  final bool inCup;

  final Map<String, int> losses;
  final ConsequenceMode mode;

  /// Identifica la ronda para no repetir el aviso de pausa. Sin él, cuenta como una
  /// ronda por cada vez que se pinta el banner.
  final String? roundKey;

  /// Texto de la cantidad para [loss] (p. ej. "−2 en la Copa", "2 tragos o agua").
  static String amountText(ConsequenceLoss loss, {bool inCup = true}) {
    final n = loss.amount;
    switch (loss.mode) {
      case ConsequenceMode.puntos:
        if (!inCup) return '−${puntosText(n)}';
        return '−$n en la Copa';
      case ConsequenceMode.tragos:
        return tragosOAgua(n);
    }
  }

  @override
  State<ConsequenceBanner> createState() => _ConsequenceBannerState();
}

class _ConsequenceBannerState extends State<ConsequenceBanner> {
  late final String _ownKey = 'banner-${identityHashCode(this)}';

  @override
  void initState() {
    super.initState();
    _maybeWarn();
  }

  @override
  void didUpdateWidget(ConsequenceBanner old) {
    super.didUpdateWidget(old);
    _maybeWarn();
  }

  void _maybeWarn() {
    final names = pauseCandidates(widget.losses, widget.mode);
    if (names.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPauseNoticeOnce(context, widget.roundKey ?? _ownKey, names);
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (final e in widget.losses.entries) {
      final loss = resolveLoss(e.value, widget.mode);
      if (loss.amount == 0) continue;
      rows.add(
        _Row(
          name: e.key,
          text: ConsequenceBanner.amountText(loss, inCup: widget.inCup),
        ),
      );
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

/// Muestra el aviso de pausa si alguien de [names] aún no lo ha visto en [roundKey].
/// Es un snackbar con "Seguir": no bloquea nada.
void showPauseNoticeOnce(
  BuildContext context,
  String roundKey,
  Iterable<String> names,
) {
  if (pauseRegistry.claim(roundKey, names).isEmpty) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: const Text(pauseNoticeText),
      duration: const Duration(seconds: 8),
      action: SnackBarAction(
        label: pauseNoticeAction,
        onPressed: messenger.hideCurrentSnackBar,
      ),
    ),
  );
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
            // Wrap: con letra grande o texto largo ("2 tragos o agua") el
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
