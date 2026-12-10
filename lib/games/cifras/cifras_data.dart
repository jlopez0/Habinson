import 'dart:convert';

/// Datos del juego de cifras: modelo y parser de `assets/content/es/cifras.json`
/// (esquema en docs/PLAN_MULTIDISPOSITIVO.md, 1.1). Dart puro: la carga desde
/// assets (necesita Flutter) vive en `cifras_deck_provider.dart`.
///
/// No reutiliza `parsePrompts`: ese parser solo admite campos de texto.
///
/// Campo opcional `estable` (bool, por defecto false; D33): `true` en cartas de
/// datos atemporales (altura de un monte, distancia de una maratón...). La
/// carta enseña "Dato estable" en lugar de "Dato de `fecha`". `fecha_dato` sigue
/// siendo obligatoria: es la fecha de consulta y la usa el control de caducidad.

const cifrasAsset = 'assets/content/es/cifras.json';

/// Versión del esquema que entiende este parser.
const kCifrasSchemaVersion = 1;

/// Categorías cerradas del mazo (se escriben tal cual en el JSON).
const kCifraCategorias = [
  'Geografía',
  'Deporte',
  'Historia',
  'Ciencia',
  'Cuerpo humano',
  'Animales',
  'Comida',
  'Dinero',
  'Cultura pop',
  'Récords',
];

/// Cómo se puntúa la respuesta: `log` por proporción (magnitudes), `lineal` por
/// diferencia (años y porcentajes).
enum CifraEscala { log, lineal }

/// Cuánto cambia el dato con el tiempo: `fijo` no cambia, `anual` se actualiza
/// cada año, `vivo` cambia cada semana.
enum CifraVolatil { fijo, anual, vivo }

/// El JSON de cifras no cumple el esquema. El mensaje nombra el id y el campo.
class CifrasFormatException implements Exception {
  const CifrasFormatException(this.message);

  final String message;

  @override
  String toString() => 'CifrasFormatException: $message';
}

/// Parsea `AAAA`, `AAAA-MM` o `AAAA-MM-DD`; `null` si no es una fecha real.
///
/// Con una fecha parcial devuelve el inicio del periodo, o el último día con
/// [finDePeriodo] (`2024` pasa a 2024-12-31, `2024-02` a 2024-02-29).
DateTime? parseCifraFecha(String texto, {bool finDePeriodo = false}) {
  final m = RegExp(r'^(\d{4})(?:-(\d{2})(?:-(\d{2}))?)?$').firstMatch(texto);
  if (m == null) return null;
  final y = int.parse(m.group(1)!);
  final mes = m.group(2) == null ? null : int.parse(m.group(2)!);
  final dia = m.group(3) == null ? null : int.parse(m.group(3)!);
  if (mes != null && (mes < 1 || mes > 12)) return null;
  if (dia != null && (dia < 1 || dia > DateTime(y, mes! + 1, 0).day)) {
    return null;
  }
  if (dia != null) return DateTime(y, mes!, dia);
  if (mes != null) return DateTime(y, mes, finDePeriodo ? DateTime(y, mes + 1, 0).day : 1);
  return finDePeriodo ? DateTime(y, 12, 31) : DateTime(y, 1, 1);
}

/// Una carta de cifras ya validada.
class CifraItem {
  const CifraItem({
    required this.id,
    required this.categoria,
    required this.pregunta,
    required this.valor,
    required this.unidad,
    required this.escala,
    required this.decimales,
    required this.fechaDato,
    required this.volatil,
    required this.fuente,
    required this.url,
    required this.verificado,
    required this.verificadoEl,
    this.estable = false,
    this.grupo,
    this.nota,
  });

  /// `cf_NNNN`, único y estable.
  final String id;
  final String categoria;

  /// Termina en `?`.
  final String pregunta;

  /// Siempre mayor que 0.
  final double valor;
  final String unidad;
  final CifraEscala escala;

  /// Decimales con que se muestra y redondea (0 a 2).
  final int decimales;

  /// Texto `AAAA`, `AAAA-MM` o `AAAA-MM-DD`: se enseña en la carta.
  final String fechaDato;

  /// Dato atemporal: la carta dice "Dato estable" en vez de enseñar la fecha.
  final bool estable;
  final CifraVolatil volatil;
  final String fuente;

  /// Siempre https.
  final String url;
  final bool verificado;
  final DateTime? verificadoEl;

  /// Cartas comparables para la mecánica Escalera (misma unidad).
  final String? grupo;

  /// Interna: la app no la muestra.
  final String? nota;

  /// Inicio del periodo de [fechaDato].
  DateTime get fechaDatoDate => parseCifraFecha(fechaDato)!;

  /// Final del periodo de [fechaDato] (igual que [fechaDatoDate] si hay día).
  DateTime get fechaDatoFin => parseCifraFecha(fechaDato, finDePeriodo: true)!;
}

/// Mazo de cifras cargado: solo los items verificados y la cabecera.
class CifrasDeck {
  CifrasDeck({
    required this.version,
    required this.revisado,
    required List<CifraItem> items,
  }) : items = List.unmodifiable(items);

  final int version;

  /// Fecha de la última revisión del mazo (`AAAA-MM-DD`).
  final String revisado;

  /// Solo `verificado == true`.
  final List<CifraItem> items;

  DateTime get fechaRevisado => parseCifraFecha(revisado)!;
}

final _idRe = RegExp(r'^cf_\d{4}$');

/// Parsea y valida el JSON de cifras. Lanza [CifrasFormatException] ante
/// cualquier incumplimiento del esquema (también en items sin verificar y en
/// ids duplicados); los items con `verificado: false` se descartan del
/// resultado, así que nunca llegan a la app.
CifrasDeck parseCifras(String raw) {
  final Object? data;
  try {
    data = jsonDecode(raw);
  } on FormatException catch (e) {
    throw CifrasFormatException('JSON no válido: ${e.message}');
  }
  if (data is! Map<String, dynamic>) {
    throw const CifrasFormatException('la raíz debe ser un objeto');
  }

  final version = data['version'];
  if (version != kCifrasSchemaVersion) {
    throw CifrasFormatException(
      'version "$version" no soportada (se esperaba $kCifrasSchemaVersion)',
    );
  }
  final revisado = data['revisado'];
  if (revisado is! String || !_esFechaCompleta(revisado)) {
    throw CifrasFormatException('revisado debe ser AAAA-MM-DD, no "$revisado"');
  }
  final lista = data['items'];
  if (lista is! List) {
    throw const CifrasFormatException('falta la lista "items"');
  }

  final ids = <String>{};
  final out = <CifraItem>[];
  for (var i = 0; i < lista.length; i++) {
    final j = lista[i];
    if (j is! Map<String, dynamic>) {
      throw CifrasFormatException('item #$i: debe ser un objeto');
    }
    final c = _parseItem(j, i);
    if (!ids.add(c.id)) {
      throw CifrasFormatException('${c.id}: id duplicado');
    }
    if (c.verificado) out.add(c);
  }
  return CifrasDeck(
    version: kCifrasSchemaVersion,
    revisado: revisado,
    items: out,
  );
}

bool _esFechaCompleta(String s) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) && parseCifraFecha(s) != null;

CifraItem _parseItem(Map<String, dynamic> j, int index) {
  final idRaw = j['id'];
  final id = idRaw is String ? idRaw : 'item #$index';

  Never fallo(String campo, String motivo) =>
      throw CifrasFormatException('$id: "$campo" $motivo');

  T? obtener<T>(String campo) {
    if (!j.containsKey(campo) || j[campo] == null) return null;
    final v = j[campo];
    if (v is! T) fallo(campo, 'tiene un tipo inesperado (${v.runtimeType})');
    return v;
  }

  String texto(String campo) {
    final v = obtener<String>(campo);
    if (v == null) fallo(campo, 'es obligatorio');
    if (v.trim().isEmpty) fallo(campo, 'está vacío');
    return v;
  }

  E enumDe<E extends Enum>(String campo, List<E> valores) {
    final v = texto(campo);
    for (final e in valores) {
      if (e.name == v) return e;
    }
    fallo(campo, 'vale "$v", fuera de ${valores.map((e) => e.name).join('/')}');
  }

  final idTexto = texto('id');
  if (!_idRe.hasMatch(idTexto)) {
    fallo('id', 'debe tener el formato cf_NNNN');
  }

  final categoria = texto('categoria');
  if (!kCifraCategorias.contains(categoria)) {
    fallo('categoria', 'vale "$categoria", fuera de la lista cerrada');
  }
  final pregunta = texto('pregunta').trim();
  if (!pregunta.endsWith('?')) fallo('pregunta', 'debe terminar en "?"');

  final valorRaw = obtener<num>('valor');
  if (valorRaw == null) fallo('valor', 'es obligatorio');
  final valor = valorRaw.toDouble();
  if (!valor.isFinite || valor <= 0) fallo('valor', 'debe ser mayor que 0');

  final unidad = texto('unidad');
  final escala = enumDe('escala', CifraEscala.values);

  final decimales = obtener<int>('decimales');
  if (decimales == null) fallo('decimales', 'es obligatorio');
  if (decimales < 0 || decimales > 2) {
    fallo('decimales', 'debe estar entre 0 y 2');
  }

  final fechaDato = texto('fecha_dato');
  if (parseCifraFecha(fechaDato) == null) {
    fallo('fecha_dato', 'debe ser AAAA, AAAA-MM o AAAA-MM-DD ("$fechaDato")');
  }
  final estable = obtener<bool>('estable') ?? false;
  final volatil = enumDe('volatil', CifraVolatil.values);
  final fuente = texto('fuente');

  final url = texto('url');
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    fallo('url', 'debe ser https ("$url")');
  }

  final verificado = obtener<bool>('verificado');
  if (verificado == null) fallo('verificado', 'es obligatorio (true/false)');
  final verificadoElRaw = obtener<String>('verificado_el');
  DateTime? verificadoEl;
  if (verificadoElRaw != null) {
    if (!_esFechaCompleta(verificadoElRaw)) {
      fallo('verificado_el', 'debe ser AAAA-MM-DD ("$verificadoElRaw")');
    }
    verificadoEl = parseCifraFecha(verificadoElRaw);
  } else if (verificado) {
    fallo('verificado_el', 'es obligatorio si verificado es true');
  }

  return CifraItem(
    id: idTexto,
    categoria: categoria,
    pregunta: pregunta,
    valor: valor,
    unidad: unidad,
    escala: escala,
    decimales: decimales,
    fechaDato: fechaDato,
    estable: estable,
    volatil: volatil,
    fuente: fuente,
    url: url,
    verificado: verificado,
    verificadoEl: verificadoEl,
    grupo: obtener<String>('grupo'),
    nota: obtener<String>('nota'),
  );
}
