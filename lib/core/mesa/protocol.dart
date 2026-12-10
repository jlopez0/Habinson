// Protocolo `mesa` v1 (plan §3.4, D31). Dart puro: solo `dart:*`.
//
// Sobre: {"p":1, "t":"<tipo>", "s":<seq>, "b":{...}}
//
// - En claro (texto JSON, sin datos personales): hola, clave, rechazo. Su
//   formato, `p:1` y `cs:1` NO cambian tras publicar (un cambio exige `p:2`).
// - Cifrado: el sobre JSON en UTF-8 es el texto plano que `SecureChannel`
//   cifra con AES-256-GCM (§3.8). Aqui solo se (de)serializa el sobre.
//
// La decodificacion es estricta con los tipos y los campos obligatorios, pero
// ignora claves de mas en el cuerpo (compatibilidad hacia delante).
import 'dart:convert';
import 'dart:typed_data';

/// Version mayor del protocolo.
const int kProtocolVersion = 1;

/// Suite de cifrado (`cs:1` = X25519 + HKDF-SHA256 + AES-256-GCM).
const int kCipherSuite = 1;

/// Largo maximo del nombre de un asiento, en caracteres.
const int kNombreMax = 16;

/// Limites de lo que se acepta de un invitado (no cambian el protocolo p:1).
const int kMaxJuegosPresentar = 16;
const int kMaxLongIdJuego = 32;
const int kMaxLongToken = 64;
const int kMaxLongIdAccion = 64;

enum ProtocolError {
  /// No es JSON, o el sobre/cuerpo/campos no tienen la forma esperada.
  malformado,

  /// `p` distinto de 1.
  versionNoSoportada,

  /// `cs` distinto de 1 en `clave`.
  suiteNoSoportada,

  /// `t` no existe en `p:1`.
  tipoDesconocido,

  /// Un mensaje cifrado llego por el canal en claro o al reves.
  canalIncorrecto,
}

class ProtocolException implements Exception {
  const ProtocolException(this.error, this.detalle, {this.version});

  final ProtocolError error;
  final String detalle;

  /// Valor de `p` recibido, si `error == versionNoSoportada`.
  final int? version;

  @override
  String toString() => 'ProtocolException(${error.name}): $detalle';
}

enum RechazoMotivo {
  version('version'),
  llena('llena'),
  enPartida('en_partida'),
  codigo('codigo'),
  espera('espera');

  const RechazoMotivo(this.wire);
  final String wire;

  static RechazoMotivo? fromWire(Object? v) {
    for (final m in values) {
      if (m.wire == v) return m;
    }
    return null;
  }
}

/// Modo de consecuencias de la mesa. Sorbos no existe en la Mesa (D31).
enum MesaModo {
  puntos,
  retos;

  /// Cualquier valor que no sea `retos` se trata como `puntos`.
  static MesaModo fromWire(Object? v) => v == 'retos' ? retos : puntos;
}

/// Mensaje del protocolo. Igualdad por tipo y cuerpo.
sealed class MesaMessage {
  const MesaMessage();

  /// Valor de `t`.
  String get tipo;

  /// Cuerpo `b` listo para `jsonEncode`.
  Map<String, Object?> toBody();

  @override
  bool operator ==(Object other) =>
      other is MesaMessage &&
      other.tipo == tipo &&
      jsonEncode(other.toBody()) == jsonEncode(toBody());

  @override
  int get hashCode => Object.hash(tipo, jsonEncode(toBody()));

  @override
  String toString() => '$tipo ${jsonEncode(toBody())}';
}

// --- En claro -------------------------------------------------------------

/// Invitado -> anfitrion.
class Hola extends MesaMessage {
  const Hola({
    required this.app,
    required this.protos,
    required this.cs,
    required this.pk,
  });

  final String app;
  final List<int> protos;
  final List<int> cs;

  /// Clave publica X25519 efimera, en base64.
  final String pk;

  /// El invitado sabe hablar `p:1` con la suite `cs:1`.
  bool get soportaV1 =>
      protos.contains(kProtocolVersion) && cs.contains(kCipherSuite);

  @override
  String get tipo => 'hola';

  @override
  Map<String, Object?> toBody() =>
      {'app': app, 'protos': protos, 'cs': cs, 'pk': pk};
}

/// Anfitrion -> invitado.
class Clave extends MesaMessage {
  const Clave({required this.cs, required this.pk});

  final int cs;
  final String pk;

  @override
  String get tipo => 'clave';

  @override
  Map<String, Object?> toBody() => {'cs': cs, 'pk': pk};
}

/// Anfitrion -> invitado.
class Rechazo extends MesaMessage {
  const Rechazo(this.motivo);

  final RechazoMotivo motivo;

  @override
  String get tipo => 'rechazo';

  @override
  Map<String, Object?> toBody() => {'motivo': motivo.wire};
}

// --- Cifrados: invitado -> anfitrion ---------------------------------------

class Presentar extends MesaMessage {
  const Presentar({required this.nombre, this.token, required this.juegos});

  final String nombre;
  final String? token;

  /// id de juego -> `gv` que tiene instalada.
  final Map<String, int> juegos;

  @override
  String get tipo => 'presentar';

  @override
  Map<String, Object?> toBody() => {
        'nombre': nombre,
        if (token != null) 'token': token,
        'juegos': juegos,
      };
}

class Accion extends MesaMessage {
  const Accion({
    required this.id,
    required this.juego,
    required this.gv,
    required this.tipoAccion,
    required this.datos,
  });

  /// El anfitrion descarta ids repetidos.
  final String id;
  final String juego;
  final int gv;
  final String tipoAccion;
  final Map<String, dynamic> datos;

  @override
  String get tipo => 'accion';

  @override
  Map<String, Object?> toBody() => {
        'id': id,
        'juego': juego,
        'gv': gv,
        'tipo': tipoAccion,
        'datos': datos,
      };
}

class Adios extends MesaMessage {
  const Adios();

  @override
  String get tipo => 'adios';

  @override
  Map<String, Object?> toBody() => const {};
}

// --- Cifrados: anfitrion -> invitado ---------------------------------------

class Bienvenida extends MesaMessage {
  const Bienvenida({required this.asiento, required this.token});

  final String asiento;
  final String token;

  @override
  String get tipo => 'bienvenida';

  @override
  Map<String, Object?> toBody() => {'asiento': asiento, 'token': token};
}

class Asiento {
  const Asiento({
    required this.id,
    required this.nombre,
    required this.color,
    required this.conectado,
  });

  final String id;
  final String nombre;
  final int color;
  final bool conectado;

  Map<String, Object?> toJson() =>
      {'id': id, 'nombre': nombre, 'color': color, 'conectado': conectado};
}

/// Mensaje `mesa` (se llama `MesaInfo` para no chocar con el concepto).
class MesaInfo extends MesaMessage {
  const MesaInfo({
    required this.asientos,
    required this.juegosComunes,
    required this.modo,
    this.enPartida = false,
    this.juego,
  });

  final List<Asiento> asientos;
  final List<String> juegosComunes;
  final MesaModo modo;

  /// Hay una partida en marcha. Campo añadido sin cambiar `p:1`: un anfitrión
  /// antiguo no lo envía (se lee como `false`) y un invitado antiguo lo ignora.
  /// Solo se emite cuando es `true`, así el cuerpo en sala es el de siempre.
  final bool enPartida;

  /// Id del juego de la partida en marcha (solo con [enPartida]).
  final String? juego;

  @override
  String get tipo => 'mesa';

  @override
  Map<String, Object?> toBody() => {
        'asientos': [for (final a in asientos) a.toJson()],
        'juegosComunes': juegosComunes,
        'modo': modo.name,
        if (enPartida) 'enPartida': true,
        if (enPartida && juego != null) 'juego': juego,
      };
}

class Vista extends MesaMessage {
  const Vista({
    required this.juego,
    required this.gv,
    required this.n,
    required this.fase,
    required this.publico,
    required this.privado,
  });

  final String juego;
  final int gv;

  /// Version del estado.
  final int n;
  final String fase;
  final Map<String, dynamic> publico;
  final Map<String, dynamic> privado;

  @override
  String get tipo => 'vista';

  @override
  Map<String, Object?> toBody() => {
        'juego': juego,
        'gv': gv,
        'n': n,
        'fase': fase,
        'publico': publico,
        'privado': privado,
      };
}

class ErrorAccion extends MesaMessage {
  const ErrorAccion({required this.id, required this.motivo});

  final String id;
  final String motivo;

  @override
  String get tipo => 'error_accion';

  @override
  Map<String, Object?> toBody() => {'id': id, 'motivo': motivo};
}

/// "Quitar de la mesa".
class Quitado extends MesaMessage {
  const Quitado();

  @override
  String get tipo => 'quitado';

  @override
  Map<String, Object?> toBody() => const {};
}

class Fin extends MesaMessage {
  const Fin({required this.motivo});

  final String motivo;

  @override
  String get tipo => 'fin';

  @override
  Map<String, Object?> toBody() => {'motivo': motivo};
}

// --- Sobre ------------------------------------------------------------------

/// Mensaje decodificado con su numero de secuencia `s`.
class MesaEnvelope {
  const MesaEnvelope(this.seq, this.msg);

  final int seq;
  final MesaMessage msg;
}

const _tiposClaro = {'hola', 'clave', 'rechazo'};
const _tiposCifrados = {
  'presentar',
  'accion',
  'adios',
  'bienvenida',
  'mesa',
  'vista',
  'error_accion',
  'quitado',
  'fin',
};

String _sobre(MesaMessage m, int seq) => jsonEncode(
    {'p': kProtocolVersion, 't': m.tipo, 's': seq, 'b': m.toBody()});

/// Serializa un mensaje del saludo (hola, clave, rechazo) a texto JSON.
String encodeClear(MesaMessage m, {int seq = 0}) {
  if (!_tiposClaro.contains(m.tipo)) {
    throw ArgumentError('${m.tipo} va cifrado, no en claro');
  }
  return _sobre(m, seq);
}

/// Texto plano (UTF-8 del sobre JSON) que se entrega a `SecureChannel`.
Uint8List encodeSecure(MesaMessage m, {int seq = 0}) {
  if (!_tiposCifrados.contains(m.tipo)) {
    throw ArgumentError('${m.tipo} va en claro, no cifrado');
  }
  return Uint8List.fromList(utf8.encode(_sobre(m, seq)));
}

/// Lee un frame de texto del saludo. Solo acepta hola, clave y rechazo.
MesaEnvelope decodeClear(String texto) => _decode(texto, claro: true);

/// Lee el texto plano ya descifrado. Acepta solo los tipos cifrados.
MesaEnvelope decodeSecure(Uint8List bytes) {
  final String texto;
  try {
    texto = utf8.decode(bytes);
  } on FormatException {
    throw const ProtocolException(ProtocolError.malformado, 'no es UTF-8');
  }
  return _decode(texto, claro: false);
}

ProtocolException _mal(String d) =>
    ProtocolException(ProtocolError.malformado, d);

MesaEnvelope _decode(String texto, {required bool claro}) {
  final Object? raiz;
  try {
    raiz = jsonDecode(texto);
  } on FormatException {
    throw _mal('no es JSON');
  }
  if (raiz is! Map<String, dynamic>) throw _mal('el sobre no es un objeto');

  final p = raiz['p'];
  if (p is! int) throw _mal('p ausente o no entero');
  if (p != kProtocolVersion) {
    throw ProtocolException(ProtocolError.versionNoSoportada, 'p=$p',
        version: p);
  }

  final t = raiz['t'];
  if (t is! String) throw _mal('t ausente o no texto');
  final esClaro = _tiposClaro.contains(t);
  if (!esClaro && !_tiposCifrados.contains(t)) {
    throw ProtocolException(ProtocolError.tipoDesconocido, t);
  }
  if (esClaro != claro) {
    throw ProtocolException(ProtocolError.canalIncorrecto,
        '$t por el canal ${claro ? 'en claro' : 'cifrado'}');
  }

  final s = raiz['s'];
  if (s is! int || s < 0) throw _mal('s ausente, negativo o no entero');

  final b = raiz['b'];
  if (b is! Map<String, dynamic>) throw _mal('b ausente o no objeto');

  return MesaEnvelope(s, _body(t, b));
}

String _str(Map<String, dynamic> b, String k) {
  final v = b[k];
  if (v is! String) throw _mal('$k ausente o no texto');
  return v;
}

int _int(Map<String, dynamic> b, String k) {
  final v = b[k];
  if (v is! int) throw _mal('$k ausente o no entero');
  return v;
}

Map<String, dynamic> _map(Map<String, dynamic> b, String k) {
  final v = b[k];
  if (v is! Map<String, dynamic>) throw _mal('$k ausente o no objeto');
  return v;
}

List<T> _lista<T>(Map<String, dynamic> b, String k) {
  final v = b[k];
  if (v is! List || v.any((e) => e is! T)) {
    throw _mal('$k ausente o con elementos de otro tipo');
  }
  return List<T>.from(v);
}

MesaMessage _body(String t, Map<String, dynamic> b) {
  switch (t) {
    case 'hola':
      return Hola(
        app: _str(b, 'app'),
        protos: _lista<int>(b, 'protos'),
        cs: _lista<int>(b, 'cs'),
        pk: _str(b, 'pk'),
      );
    case 'clave':
      final cs = _int(b, 'cs');
      if (cs != kCipherSuite) {
        throw ProtocolException(ProtocolError.suiteNoSoportada, 'cs=$cs');
      }
      return Clave(cs: cs, pk: _str(b, 'pk'));
    case 'rechazo':
      final m = RechazoMotivo.fromWire(b['motivo']);
      if (m == null) throw _mal('motivo desconocido');
      return Rechazo(m);
    case 'presentar':
      final token = b['token'];
      if (token != null && token is! String) throw _mal('token no es texto');
      if (token is String && token.length > kMaxLongToken) {
        throw _mal('token demasiado largo');
      }
      final juegos = _map(b, 'juegos');
      if (juegos.length > kMaxJuegosPresentar) throw _mal('demasiados juegos');
      for (final e in juegos.entries) {
        if (e.value is! int) throw _mal('juegos: version no entera');
        if (e.key.length > kMaxLongIdJuego) throw _mal('juegos: id muy largo');
      }
      return Presentar(
        nombre: _str(b, 'nombre'),
        token: token as String?,
        juegos: juegos.map((k, v) => MapEntry(k, v as int)),
      );
    case 'accion':
      final idAccion = _str(b, 'id');
      if (idAccion.length > kMaxLongIdAccion) throw _mal('id muy largo');
      return Accion(
        id: idAccion,
        juego: _str(b, 'juego'),
        gv: _int(b, 'gv'),
        tipoAccion: _str(b, 'tipo'),
        datos: _map(b, 'datos'),
      );
    case 'adios':
      return const Adios();
    case 'bienvenida':
      return Bienvenida(asiento: _str(b, 'asiento'), token: _str(b, 'token'));
    case 'mesa':
      final asientos = b['asientos'];
      if (asientos is! List) throw _mal('asientos ausente o no lista');
      return MesaInfo(
        asientos: [
          for (final a in asientos)
            if (a is Map<String, dynamic>)
              Asiento(
                id: _str(a, 'id'),
                nombre: _str(a, 'nombre'),
                color: _int(a, 'color'),
                conectado: a['conectado'] is bool
                    ? a['conectado'] as bool
                    : throw _mal('conectado no es booleano'),
              )
            else
              throw _mal('asiento no es objeto'),
        ],
        juegosComunes: _lista<String>(b, 'juegosComunes'),
        modo: MesaModo.fromWire(b['modo']),
        enPartida: b['enPartida'] == true,
        juego: b['enPartida'] == true && b['juego'] is String
            ? b['juego'] as String
            : null,
      );
    case 'vista':
      return Vista(
        juego: _str(b, 'juego'),
        gv: _int(b, 'gv'),
        n: _int(b, 'n'),
        fase: _str(b, 'fase'),
        publico: _map(b, 'publico'),
        privado: _map(b, 'privado'),
      );
    case 'error_accion':
      return ErrorAccion(id: _str(b, 'id'), motivo: _str(b, 'motivo'));
    case 'quitado':
      return const Quitado();
    case 'fin':
      return Fin(motivo: _str(b, 'motivo'));
  }
  throw ProtocolException(ProtocolError.tipoDesconocido, t);
}

// --- Nombre -----------------------------------------------------------------

bool _esControl(int c) =>
    c < 0x20 ||
    (c >= 0x7f && c <= 0x9f) ||
    c == 0x2028 ||
    c == 0x2029 ||
    // Ancho cero, marcas de direccion y controles bidi (suplantan nombres).
    (c >= 0x200b && c <= 0x200f) ||
    (c >= 0x202a && c <= 0x202e) ||
    (c >= 0x2066 && c <= 0x2069) ||
    c == 0xfeff;

String _recortar(String s, int max) {
  final r = s.runes.toList();
  return r.length <= max ? s : String.fromCharCodes(r.take(max)).trimRight();
}

/// Normaliza el nombre que pide un invitado (plan §3.4). Devuelve `null` si no
/// vale: vacio o con saltos de linea / caracteres de control. Recorta espacios,
/// limita a [kNombreMax] caracteres y, si ya existe en [existentes] (sin
/// distinguir mayusculas), anade " 2", " 3"...
String? normalizarNombre(String crudo, Iterable<String> existentes) {
  if (crudo.runes.any(_esControl)) return null;
  final base = _recortar(crudo.trim(), kNombreMax);
  if (base.isEmpty) return null;

  final usados = {for (final e in existentes) e.toLowerCase()};
  if (!usados.contains(base.toLowerCase())) return base;
  for (var n = 2;; n++) {
    final sufijo = ' $n';
    final cand = _recortar(base, kNombreMax - sufijo.length) + sufijo;
    if (!usados.contains(cand.toLowerCase())) return cand;
  }
}
