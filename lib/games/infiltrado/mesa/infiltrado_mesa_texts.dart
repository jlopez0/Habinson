/// Textos de El Infiltrado en la Mesa (B8.2). Dart puro.
///
/// TODO-CONTENIDO (B8.2 / B9): provisionales, los revisa `contenido-fiesta`.
/// Sin Sorbos: en la Mesa solo hay Fichas y Retos (D31).
abstract final class InfiltradoMesaTexts {
  static const titulo = 'El Infiltrado';
  static const barajando = 'Repartiendo roles…';

  // --- Ajustes de la sala ---------------------------------------------------
  static const infiltradosTitulo = 'Infiltrados';
  static const nivelTitulo = 'Nivel de las palabras';
  static const nivelSuave = 'Suave';
  static const nivelPicante = 'Picante';
  static const debateTitulo = 'Debate';
  static const sinReloj = 'Sin reloj';
  static String debateMinutos(int segundos) => '${segundos ~/ 60} min';

  static const dosInfiltrados =
      'Con 2 infiltrados hacen falta 5 jugadores o más.';
  static const reglas =
      'Cada uno ve su tarjeta en su móvil: todos tienen la misma palabra salvo '
      'el infiltrado, que solo sabe la categoría. La palabra se elige sola y '
      'nadie la ve antes.';
  static String necesita(int n) => 'Hacen falta al menos $n jugadores.';
  static const barajandoPalabras = 'Barajando palabras…';
  static const errorPalabras = 'No se pudieron cargar las palabras.';
  static const sinPalabras = 'No quedan palabras con este nivel.';
  static const barajarDeNuevo = 'Barajar todas de nuevo';

  // --- Revelación -----------------------------------------------------------
  static const verTarjeta = 'Ver mi tarjeta';
  static const ocultarTarjeta = 'Ocultar mi tarjeta';
  static const tarjetaOculta =
      'Tu tarjeta está oculta. Que no la vea nadie más.';
  static const categoria = 'Categoría';
  static const laPalabra = 'La palabra';
  static const eresInfiltrado = 'Eres el infiltrado';
  static const pistaInfiltrado =
      'No sabes la palabra. Escucha, disimula y adivínala.';
  static const pistaCivil =
      'Da pistas sin decirla. El infiltrado tiene la oreja puesta.';
  static const listo = 'Listo, ya la he visto';
  static const listoEsperando = 'Hecho. Esperando a que todos vean su tarjeta.';
  static const yaListo = 'Ya la ha visto';

  // --- Debate ---------------------------------------------------------------
  static const debateAyuda =
      'Una pista por cabeza, sin decir la palabra. Descubrid quién va de farol.';
  static const aVotar = 'A votar';
  static const tiempo = '¡Tiempo!';
  static String tiempoRestante(String t) => 'Tiempo restante $t';
  static const seAcaboElTiempo = 'Se acabó el tiempo';

  // --- Votación -------------------------------------------------------------
  static const votaTitulo = '¿Quién es el infiltrado?';
  static const votaAyuda =
      'Votad a la vez. Nadie ve vuestro voto hasta el recuento.';
  static String desempate(List<String> nombres) =>
      'Empate. Se vota otra vez, solo entre ${_lista(nombres)}.';

  // --- Última oportunidad ---------------------------------------------------
  static String eraElInfiltrado(String nombre) => '¡$nombre era el infiltrado!';
  static String ultimaOportunidadPropia(String categoria) =>
      'Última oportunidad: si aciertas la palabra de "$categoria", ganas igualmente. '
      'Los demás no ven lo que escribes.';
  static String ultimaOportunidadAjena(String nombre) =>
      '$nombre se juega su última carta: si acierta la palabra, gana igualmente.';
  static const palabraHint = 'La palabra era…';
  static const comprobar = 'Comprobar';
  static const niIdea = 'Ni idea';
  static const enviado = 'Enviado. Esperando el resultado.';

  // --- Resultado ------------------------------------------------------------
  static const selloInfiltrado = 'INFILTRADO';
  static const selloSalvados = 'SALVADOS';
  static const loHabeisPillado = '¡Lo habéis pillado!';
  static const aciertoLaPalabra = '¡Acertó la palabra!';
  static const seEscapa = 'El infiltrado se escapa';
  static const empateNadie = 'Empate a votos: nadie se sienta en el banquillo.';
  static String pasabaPorAlli(String nombre) =>
      'Acusasteis a $nombre, pero pasaba por allí.';
  static String adivinoLaPalabra(String nombre) =>
      '$nombre estaba cazado, pero adivinó la palabra y gana igualmente.';
  static String buenOjo(String nombre) =>
      'Acusasteis a $nombre y era el infiltrado. Buen ojo.';
  static String laPalabraEra(String categoria) => 'La palabra era ($categoria)';
  static const infiltradoEra = 'El infiltrado era';
  static const infiltradosEran = 'Los infiltrados eran';
  static const votos = 'Votos';
  static String nVotos(int n) => n == 1 ? '1 voto' : '$n votos';
  static const nadiePaga = 'Esta ronda nadie paga.';

  // --- Partida cortada ------------------------------------------------------
  static const abortoPocos =
      'Se han ido demasiados jugadores. La ronda se queda sin resultado.';
  static const abortoSinInfiltrado =
      'Se ha ido el infiltrado. La ronda se queda sin resultado.';

  // --- Fuera de la partida y salida ----------------------------------------
  static const fueraDeLaPartida =
      'Te has quedado fuera de esta ronda. Puedes seguir mirando.';
  static const volverALaSala = 'Otra ronda en la sala';
  static const alVolverALaSala =
      'Quien abrió la mesa os devuelve a la sala para elegir otra partida.';

  static String _lista(List<String> n) => n.length <= 1
      ? n.join()
      : '${n.sublist(0, n.length - 1).join(', ')} y ${n.last}';
}
