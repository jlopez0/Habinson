import '../../core/consequences/consequences.dart';
import 'cifras_data.dart';
import 'cifras_format.dart';
import 'domain/cifras_scoring.dart';
import 'domain/cifras_table.dart';

/// Todos los textos visibles del juego de cifras (sin Flutter, para poder
/// probarlos). Las pantallas no llevan cadenas sueltas: A3.3 revisa este
/// archivo.
///
/// Criterio de las dos capas (D19): la consecuencia va en la unidad del modo
/// (reto o sorbo) y solo en Fichas se habla de fichas. "Pagan" y "Suman" son de
/// Fichas; en Retos y Sorbos se dice "Les toca" y "Bien jugado". En Sorbos la
/// alternativa "o agua o reto" va siempre en el importe (`ConsequenceBanner`) y
/// en la regla de la preparación.
///
/// El juego se llama "Cifras Locas"; "A ojo", "Más o menos" y "El farol" son sus
/// mecánicas. Textos revisados en A3.3.
abstract final class CifrasTexts {
  // --- Módulo -------------------------------------------------------------

  static const titulo = 'Cifras Locas';
  static const subtitulo = 'Cifras de verdad. Apunta bien';
  static const ayudaId = 'cifras';

  // --- Preparación --------------------------------------------------------

  static const quienJuega = '¿Quién juega?';
  static const mecanicaTitulo = 'Mecánica';
  static const rondasTitulo = 'Rondas';
  static const comoSeResponde = 'Cómo se responde';
  static const enSecreto = 'En secreto';
  static const aVivaVoz = 'A viva voz';
  static const empezar = 'Empezar';
  static const barajando = 'Barajando cartas…';
  static const sinCartas = 'No hay cartas disponibles';
  static const errorCartas = 'No se pudieron cargar las cartas';
  static const sinCuadra =
      'Sin cuadra se juega a viva voz y no se apunta nada: solo cartas y cifras.';
  static const formaCuadra = 'Forma la cuadra para llevar la cuenta.';

  static String rondasLabel(int n) => '$n rondas';

  static String eligeAlMenos(int n) => 'Elige al menos $n jugadores';

  static String necesita(int n) => 'Necesita $n jugadores o más';

  static String hacenFalta(int n, int hay) =>
      'Hacen falta al menos $n jugadores (ahora: $hay).';

  /// Frase de reglas de la cabecera según el modo.
  static String reglaGeneral(ConsequenceMode modo) {
    const base =
        'Cada carta esconde una cifra real. Afinad todo lo que podáis: ';
    switch (modo) {
      case ConsequenceMode.puntos:
        return '${base}quien acierta suma fichas y quien falla las paga. Cada mecánica dice cuántas.';
      case ConsequenceMode.retos:
        return '${base}a quien falla le toca un reto.';
      case ConsequenceMode.sorbos:
        return '${base}a quien falla le tocan sorbos, los que marque cada mecánica. Siempre o agua o reto.';
    }
  }

  /// Aviso de la preparación: con 2 jugadores A ojo nunca castiga (el −1 del más
  /// lejano pide 3 o más), así que fuera de Fichas no le tocaría nada a nadie.
  /// `null` si no procede (Fichas, otra mecánica o 3 o más jugadores).
  static String? avisoPocosJugadores(
    ConsequenceMode modo,
    CifrasMecanica m,
    int jugadores,
  ) => modo != ConsequenceMode.puntos && m == CifrasMecanica.aOjo && jugadores == 2
      ? 'Con 2 jugadores no le toca a nadie: solo cuenta quien más se acerca. Con 3 o más, le toca a quien más se aleja.'
      : null;

  static String mecanicaNombre(CifrasMecanica m) => switch (m) {
    CifrasMecanica.aOjo => 'A ojo',
    CifrasMecanica.masMenos => 'Más o menos',
    CifrasMecanica.farol => 'El farol',
  };

  /// Cómo se juega y se puntúa [m]. Los números solo en Fichas (D19).
  static String mecanicaReglas(CifrasMecanica m, ConsequenceMode modo) {
    final f = modo == ConsequenceMode.puntos;
    switch (m) {
      case CifrasMecanica.aOjo:
        return f
            ? 'Cada uno da su cifra. Quien más se acerca: +2 (+3 si la clava). Con 5 o más, el segundo: +1. Con 3 o más, quien más se aleja: −1.'
            : 'Cada uno da su cifra. Con 3 o más jugadores, a quien más se aleja le toca.';
      case CifrasMecanica.masMenos:
        return f
            ? 'La carta da una referencia. ¿El valor real es más o menos? Acierto: +1. Fallo: −1.'
            : 'La carta da una referencia. ¿El valor real es más o menos? A quien falla le toca.';
      case CifrasMecanica.farol:
        return f
            ? 'El Sabio ve el valor y enseña la verdad o se marca un farol. Los demás votan. Acierto: +1. Fallo: −1. El Sabio: +1 por cada uno que pica (máximo 3); si nadie pica, −1.'
            : 'El Sabio ve el valor y enseña la verdad o se marca un farol. Los demás votan. A quien pica, le toca. Si nadie pica, le toca al Sabio.';
    }
  }

  // --- Pasar el móvil -----------------------------------------------------

  static const pasaElMovil = 'Pasa el móvil a';

  static String progresoRonda(int n) => 'Ronda $n';

  static String soyResponder(String nombre) => 'Soy $nombre, ver la carta';

  static String soySabio(String nombre) => 'Soy $nombre, ver el valor';

  static String soyVotar(String nombre) => 'Soy $nombre, votar';

  // --- Ronda --------------------------------------------------------------

  static String tituloRonda(int n) => 'Ronda $n';

  static const datoEstable = 'Dato estable';
  static String datoDe(String fechaDato) => 'Dato de ${fechaLegible(fechaDato)}';

  static const referenciaTitulo = 'Referencia';
  static const preguntaMasMenos = 'El valor real, ¿es más o menos que la referencia?';
  static const mas = 'Más';
  static const menos = 'Menos';
  static const masSemantica = 'Más que la referencia';
  static const menosSemantica = 'Menos que la referencia';

  static const verdad = 'Verdad';
  static const farol = 'Farol';
  static const preguntaFarol = '¿Es verdad o un farol?';

  static String cifraQueEnsena(String sabio) => '$sabio enseña esta cifra';

  static const eresSabio = 'Eres el Sabio de esta ronda';
  static const valorSoloTu = 'El valor real (solo lo ves tú)';
  static const eligeQueEnsenas = 'Elige qué enseñas a los demás';
  static const sabioAviso =
      'Cuando elijas, pasa el móvil sin que nadie vea la pantalla.';

  static String ensenarVerdad(String cifra) => 'Enseñar la verdad ($cifra)';

  static String marcarFarol(String cifra) => 'Marcarme un farol ($cifra)';

  static const todosHanRespondido = 'Todos han respondido';
  static const reveladValor = 'Revelad el valor real.';
  static const revelar = 'Revelar';

  // --- Viva voz -----------------------------------------------------------

  static const decididAVivaVoz = 'Decidid a viva voz';
  static const instruccionAOjo =
      'Cada uno dice su cifra en voz alta. Cuando hayáis hablado todos, revelad el valor.';
  static const instruccionMasMenos =
      'A la de tres: pulgar arriba si es más, pulgar abajo si es menos.';
  static const instruccionSinCuadra =
      'Decid vuestra cifra en voz alta y revelad el valor.';
  static const revelarValor = 'Revelar el valor';
  static const quienSeAcercoMas = '¿Quién se acercó más?';
  static const loClavo = 'La clavó';
  static const quienSeFueMasLejos = '¿Quién se fue más lejos?';
  static const quienFueSegundo = '¿Quién quedó segundo?';
  static const quienFallo = '¿Quién falló?';
  static const nadieFallo = 'Si nadie falló, no marques a nadie.';
  static const eligeAlMenosUno = 'Elige al menos a uno.';
  static const anotar = 'Anotar';
  static const siguienteCarta = 'Siguiente carta';

  // --- Revelado -----------------------------------------------------------

  static const valorReal = 'Valor real';
  static const clavado = 'Clavado';

  static String fuente(String f) => 'Fuente: $f';

  static String respuestaDe(String nombre) => 'Respuesta de $nombre';

  static const acerto = 'Acertó';
  static const fallo = 'Falló';

  static String votoMasMenos(MasMenos v) => v == MasMenos.mas ? mas : menos;

  static String votoFarol(VotoFarol v) => v == VotoFarol.verdad ? verdad : farol;

  static String sabioEnsenoFarol(String sabio, bool esFarol) => esFarol
      ? '$sabio se marcó un farol'
      : '$sabio dijo la verdad';

  static String cifraMostrada(String cifra) => 'Cifra enseñada: $cifra';

  static String referenciaValor(String cifra) => 'Referencia: $cifra';

  static const siguienteRonda = 'Siguiente ronda';
  static const verResultado = 'Ver resultado';

  /// Cabecera de quien puntúa. "Suman" es de Fichas.
  static String ganan(ConsequenceMode modo) =>
      modo == ConsequenceMode.puntos ? 'Suman' : 'Bien jugado';

  /// Cabecera de quien paga. "Pagan" es de Fichas.
  static String pagan(ConsequenceMode modo) =>
      modo == ConsequenceMode.puntos ? 'Pagan' : 'Les toca';

  /// "Suman: Ana (+2), Luis (+1)" en Fichas; "Bien jugado: Ana, Luis" fuera.
  static String gananLinea(ConsequenceMode modo, Map<String, int> porNombre) {
    final gana = {
      for (final e in porNombre.entries)
        if (e.value > 0) e.key: e.value,
    };
    if (gana.isEmpty) return '';
    final lista = modo == ConsequenceMode.puntos
        ? [for (final e in gana.entries) '${e.key} (+${e.value})']
        : gana.keys.toList();
    return '${ganan(modo)}: ${lista.join(', ')}';
  }

  static String nadiePaga(ConsequenceMode modo) => modo == ConsequenceMode.puntos
      ? 'Nadie paga esta ronda.'
      : 'A nadie le toca esta ronda.';

  // --- Resultado ----------------------------------------------------------

  static const resultadoTitulo = 'Resultado';
  static const finDePartida = 'Fin de la partida';
  static const finSinCuadra = 'Se acabaron las cartas';
  static const pocosJugadores = 'Se han ido demasiados jugadores.';
  static const otraPartida = 'Otra partida';
  static const menu = 'Menú';

  /// "Ana", "Ana y Luis", "Ana, Luis y Eva".
  static String listaNombres(List<String> nombres) => nombres.length <= 1
      ? nombres.join()
      : '${nombres.sublist(0, nombres.length - 1).join(', ')} y ${nombres.last}';

  static String mejorOjo(List<String> nombres) =>
      'Mejor ojo: ${listaNombres(nombres)}';

  static const clasificacion = 'Clasificación';

  static String totalFichas(int n) =>
      '${n > 0 ? '+' : n < 0 ? '−' : ''}${n.abs()} ${n.abs() == 1 ? 'ficha' : 'fichas'}';

  // --- Salir y vacíos -----------------------------------------------------

  static const salirTitulo = '¿Salir de la partida?';
  static const salirCuerpo = 'La partida en curso se pierde.';
  static const seguir = 'Seguir';
  static const salir = 'Salir';
  static const sinPartida = 'Aquí no hay ninguna cifra en juego.';
  static const prepararPartida = 'Preparar partida';

  // --- Cifras y fechas ----------------------------------------------------

  static const _meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  /// `2024` → "2024"; `2024-03` → "marzo de 2024"; `2024-03-05` →
  /// "5 de marzo de 2024". Un texto que no es fecha se devuelve tal cual.
  static String fechaLegible(String fechaDato) {
    final m = RegExp(r'^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$').firstMatch(fechaDato);
    if (m == null) return fechaDato;
    final anio = m.group(1)!;
    final mes = m.group(2) == null ? null : int.parse(m.group(2)!);
    final dia = m.group(3) == null ? null : int.parse(m.group(3)!);
    if (mes == null || mes < 1 || mes > 12) return anio;
    final nombre = _meses[mes - 1];
    return dia == null ? '$nombre de $anio' : '$dia de $nombre de $anio';
  }

  /// `true` si la cifra es un año o una edad (lineal en `años`): sin separador
  /// de miles ni botones de escala.
  static bool esAnio(CifraEscala escala, String unidad) =>
      escala == CifraEscala.lineal && unidad == 'años';

  /// "112.729.484 habitantes (112,73 millones)"; los porcentajes con espacio
  /// ("45 %").
  static String cifraConUnidad(
    double valor, {
    required String unidad,
    required int decimales,
    required CifraEscala escala,
    bool abreviar = true,
  }) {
    final anio = esAnio(escala, unidad);
    final base = formatCifra(valor, decimales: decimales, anio: anio);
    final abrev = anio || !abreviar ? null : abreviarCifra(valor);
    final u = unidad.isEmpty ? '' : ' $unidad';
    return abrev == null ? '$base$u' : '$base$u ($abrev)';
  }
}
