/// Textos de las vistas de asiento del juego de cifras en la Mesa (B7.2). Dart
/// puro. Lo que ya existe en `CifrasTexts` o `MesaTexts` se reutiliza; aquí solo
/// lo que es propio de jugar cada uno con su móvil.
///
/// TODO-CONTENIDO (A3.3 / B9): provisionales, los revisa `contenido-fiesta`.
/// Sin Sorbos: en la Mesa solo hay Fichas y Retos (D31).
abstract final class CifrasMesaTexts {
  /// "Tu voto: Más".
  static String tuVoto(String voto) => 'Tu voto: $voto';

  /// Lo que ve quien no es el Sabio mientras el Sabio elige.
  static String sabioEligiendo(String nombre) =>
      '$nombre ve el valor y está eligiendo qué enseña.';

  /// Lo que ve el Sabio tras elegir.
  static String tuEleccion({required bool farol}) =>
      farol ? 'Has marcado un farol.' : 'Has enseñado la verdad.';

  static const esperandoVotos = 'Esperando los votos de los demás.';
  static const esperandoSabio = 'Esperando al Sabio.';

  /// Quien se ha quedado fuera con "Seguir sin X".
  static const fueraDeLaPartida =
      'Te has quedado fuera de esta partida. Puedes seguir mirando.';

  static const tuRespuestaTitulo = 'Tu respuesta';
  static const revelarAviso = 'El valor sale a la vez en todos los móviles.';

  /// Pantalla final.
  static const volverALaSala = 'Volver a la sala';
  static const alVolverALaSala =
      'Quien abrió la mesa os devuelve a la sala para elegir otra partida.';
}
