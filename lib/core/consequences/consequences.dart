/// Modo de consecuencias: qué pasa "en la vida real" cuando un jugador pierde fichas.
/// `tragos` (por defecto, solo con +18 confirmado) y `puntos` (neutro, sin alcohol).
/// Lógica pura (sin Flutter) para poder probarla.
enum ConsequenceMode { tragos, puntos }

/// Máximo de fichas en una apuesta normal.
const int kMaxChipsPerBet = 5;

/// Intensidad máxima de las cartas de los mazos (1 a 3).
/// No limita los tragos: 1 ficha = 1 sorbo, sin tope (D28).
const int kRoundCap = 3;

/// Lo que paga un jugador tras perder [chips] fichas.
class ConsequenceLoss {
  const ConsequenceLoss(this.mode, this.amount);

  final ConsequenceMode mode;

  /// Puntos (fichas) o sorbos según [mode].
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

/// Traduce las [chips] perdidas a lo que paga el jugador en [mode].
/// puntos = fichas; tragos = una ficha, un sorbo (sin tope, D28). Negativos cuentan como 0.
ConsequenceLoss resolveLoss(int chips, ConsequenceMode mode) =>
    ConsequenceLoss(mode, chips < 0 ? 0 : chips);

/// Nota bajo el resultado de un juego que suma a la Copa. La Copa va en fichas (D19): solo
/// en Fichas se nombra la unidad; en Tragos no se habla de fichas fuera de la Copa.
String cupNoteText(ConsequenceMode mode) => mode == ConsequenceMode.puntos
    ? 'Fichas anotadas en la Copa de la noche.'
    : 'Ya cuenta en la Copa de la noche.';
