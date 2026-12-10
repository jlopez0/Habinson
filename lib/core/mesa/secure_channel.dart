import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Fallo de cifrado del canal: trama corta, alterada, repetida, saltada, de
/// la direccion equivocada o cifrada con otro codigo. Quien lo recibe cierra
/// la conexion (o responde `rechazo: codigo` si es el primer `presentar`).
class SecureChannelException implements Exception {
  const SecureChannelException(this.message);
  final String message;
  @override
  String toString() => 'SecureChannelException: $message';
}

/// Par de claves X25519 efimero de un saludo.
class SecureKeyPair {
  const SecureKeyPair(this.keyPair, this.publicKey);
  final SimpleKeyPair keyPair;
  final Uint8List publicKey;
}

/// Canal cifrado `cs:1` de la Mesa (D31, plan 3.8). Dart puro.
///
/// Saludo: X25519 efimero en cada conexion. Derivacion: HKDF-SHA256 con sal =
/// las 3 letras del codigo en mayusculas e info `habinson-mesa-cs1`; 64 bytes,
/// los 32 primeros para invitado->anfitrion y los 32 siguientes para
/// anfitrion->invitado. Mensajes: AES-256-GCM con nonce de 12 bytes = 4 de
/// direccion + contador de 64 bits desde 0.
///
/// Trama: `contador (8 bytes, big endian) || cifrado || mac (16)`. El
/// receptor exige que el contador sea exactamente el siguiente.
class SecureChannel {
  SecureChannel._(this._sendKey, this._recvKey, this._sendDir, this._recvDir);

  static const info = 'habinson-mesa-cs1';
  static const _overhead = 8 + 16;
  static final _guestToHost = Uint8List.fromList([0, 0, 0, 1]);
  static final _hostToGuest = Uint8List.fromList([0, 0, 0, 2]);
  static final _aes = AesGcm.with256bits();

  final SecretKey _sendKey;
  final SecretKey _recvKey;
  final Uint8List _sendDir;
  final Uint8List _recvDir;
  int _sendCounter = 0;
  int _recvCounter = 0;

  /// Genera un par X25519 nuevo para un saludo.
  static Future<SecureKeyPair> newKeyPair() async {
    final kp = await X25519().newKeyPair();
    final pub = await kp.extractPublicKey();
    return SecureKeyPair(kp, Uint8List.fromList(pub.bytes));
  }

  /// Calcula el secreto compartido, deriva las claves y devuelve el canal.
  static Future<SecureChannel> establish({
    required SimpleKeyPair local,
    required List<int> remotePublicKey,
    required String code,
    required bool isHost,
  }) async {
    if (remotePublicKey.length != 32) {
      throw const SecureChannelException('clave publica invalida');
    }
    final shared = await X25519().sharedSecretKey(
      keyPair: local,
      remotePublicKey: SimplePublicKey(
        remotePublicKey,
        type: KeyPairType.x25519,
      ),
    );
    final okm = await Hkdf(hmac: Hmac.sha256(), outputLength: 64).deriveKey(
      secretKey: shared,
      nonce: code.toUpperCase().codeUnits,
      info: info.codeUnits,
    );
    final bytes = await okm.extractBytes();
    final guestKey = SecretKey(bytes.sublist(0, 32));
    final hostKey = SecretKey(bytes.sublist(32, 64));
    return isHost
        ? SecureChannel._(hostKey, guestKey, _hostToGuest, _guestToHost)
        : SecureChannel._(guestKey, hostKey, _guestToHost, _hostToGuest);
  }

  Uint8List _nonce(Uint8List dir, int counter) {
    final n = Uint8List(12)..setRange(0, 4, dir);
    ByteData.sublistView(n).setUint64(4, counter);
    return n;
  }

  /// Cifra un mensaje y avanza el contador de envio.
  Future<Uint8List> seal(List<int> plaintext) async {
    final counter = _sendCounter++;
    final box = await _aes.encrypt(
      plaintext,
      secretKey: _sendKey,
      nonce: _nonce(_sendDir, counter),
    );
    final out = Uint8List(_overhead + box.cipherText.length);
    ByteData.sublistView(out).setUint64(0, counter);
    out.setRange(8, 8 + box.cipherText.length, box.cipherText);
    out.setRange(8 + box.cipherText.length, out.length, box.mac.bytes);
    return out;
  }

  /// Descifra una trama. Lanza [SecureChannelException] si no es la esperada.
  Future<Uint8List> open(List<int> frame) async {
    if (frame.length < _overhead) {
      throw const SecureChannelException('trama demasiado corta');
    }
    final data = Uint8List.fromList(frame);
    final counter = ByteData.sublistView(data).getUint64(0);
    if (counter != _recvCounter) {
      throw const SecureChannelException('contador inesperado');
    }
    final box = SecretBox(
      data.sublist(8, data.length - 16),
      nonce: _nonce(_recvDir, counter),
      mac: Mac(data.sublist(data.length - 16)),
    );
    try {
      final plain = await _aes.decrypt(box, secretKey: _recvKey);
      _recvCounter++;
      return Uint8List.fromList(plain);
    } on SecretBoxAuthenticationError {
      throw const SecureChannelException('no se puede descifrar');
    }
  }
}
