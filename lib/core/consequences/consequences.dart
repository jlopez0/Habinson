/// Modo de consecuencias: qué pasa "en la vida real" cuando un jugador pierde.
/// `tragos` (por defecto, solo con +18 confirmado) y `puntos` (neutro, sin alcohol).
/// Lógica pura (sin Flutter) para poder probarla.
enum ConsequenceMode { tragos, puntos }

/// Máximo en una apuesta normal.
const int kMaxChipsPerBet = 5;

/// Intensidad máxima de las cartas de los mazos (1 a 3).
/// No limita los tragos: 1 punto = 1 trago, sin tope (D28, D35).
const int kRoundCap = 3;

/// Lo que le toca a un jugador tras perder [chips] (puntos o tragos).
class ConsequenceLoss {
  const ConsequenceLoss(this.mode, this.amount);

  final ConsequenceMode mode;

  /// Puntos o tragos según [mode].
  final int amount;

  /// En tragos, la alternativa del agua debe estar siempre a la vista.
  bool get hasAlternative => mode == ConsequenceMode.tragos && amount > 0;

  @override
  bool operator ==(Object other) =>
      other is ConsequenceLoss && other.mode == mode && other.amount == amount;

  @override
  int get hashCode => Object.hash(mode, amount);

  @override
  String toString() => 'ConsequenceLoss($mode, $amount)';
}

/// Traduce lo perdido ([chips]) a lo que le toca al jugador en [mode].
/// Un punto, un trago (sin tope, D28 y D35; plan B: tope aquí). Negativos cuentan como 0.
ConsequenceLoss resolveLoss(int chips, ConsequenceMode mode) =>
    ConsequenceLoss(mode, chips < 0 ? 0 : chips);
