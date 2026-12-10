import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/mesa/secure_channel.dart';

String _hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

Uint8List _unhex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2) int.parse(s.substring(i, i + 2), radix: 16),
]);

Future<(SecureChannel, SecureChannel)> _par(
  String codeHost,
  String codeGuest,
) async {
  final host = await SecureChannel.newKeyPair();
  final guest = await SecureChannel.newKeyPair();
  final h = await SecureChannel.establish(
    local: host.keyPair,
    remotePublicKey: guest.publicKey,
    code: codeHost,
    isHost: true,
  );
  final g = await SecureChannel.establish(
    local: guest.keyPair,
    remotePublicKey: host.publicKey,
    code: codeGuest,
    isHost: false,
  );
  return (h, g);
}

void main() {
  test('X25519 cumple el vector RFC 7748 6.1 (el paquete corre en Dart puro)', () async {
    final alice = await X25519().newKeyPairFromSeed(
      _unhex('77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a'),
    );
    final bobPub = SimplePublicKey(
      _unhex('de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f'),
      type: KeyPairType.x25519,
    );
    final shared = await X25519().sharedSecretKey(
      keyPair: alice,
      remotePublicKey: bobPub,
    );
    expect(
      _hex(await shared.extractBytes()),
      '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742',
    );
  });

  test('ida y vuelta en las dos direcciones', () async {
    final (h, g) = await _par('ABC', 'ABC');
    final a = await h.open(await g.seal(utf8.encode('hola anfitrion')));
    expect(utf8.decode(a), 'hola anfitrion');
    final b = await g.open(await h.seal(utf8.encode('hola invitado')));
    expect(utf8.decode(b), 'hola invitado');
  });

  test('el codigo no distingue mayusculas', () async {
    final (h, g) = await _par('abc', 'ABC');
    expect(utf8.decode(await h.open(await g.seal(utf8.encode('x')))), 'x');
  });

  test('codigo equivocado: no descifra', () async {
    final (h, g) = await _par('ABC', 'ABD');
    expect(
      () async => h.open(await g.seal(utf8.encode('presentar'))),
      throwsA(isA<SecureChannelException>()),
    );
  });

  test('el contador es estricto: repetir una trama falla', () async {
    final (h, g) = await _par('ABC', 'ABC');
    final t = await g.seal(utf8.encode('uno'));
    await h.open(t);
    expect(() => h.open(t), throwsA(isA<SecureChannelException>()));
  });

  test('el contador es estricto: saltarse una trama falla', () async {
    final (h, g) = await _par('ABC', 'ABC');
    await g.seal(utf8.encode('perdida'));
    final t2 = await g.seal(utf8.encode('dos'));
    expect(() => h.open(t2), throwsA(isA<SecureChannelException>()));
  });

  test('una trama alterada falla', () async {
    final (h, g) = await _par('ABC', 'ABC');
    final t = await g.seal(utf8.encode('uno'));
    t[t.length - 1] ^= 1;
    expect(() => h.open(t), throwsA(isA<SecureChannelException>()));
  });

  test('una trama truncada falla', () async {
    final (h, _) = await _par('ABC', 'ABC');
    expect(() => h.open(Uint8List(10)), throwsA(isA<SecureChannelException>()));
  });

  test('no se puede devolver al emisor su propia trama (reflejo)', () async {
    final (h, g) = await _par('ABC', 'ABC');
    final t = await g.seal(utf8.encode('uno'));
    expect(() => g.open(t), throwsA(isA<SecureChannelException>()));
    await h.open(t);
  });

  test('dos saludos dan claves distintas (efimeras)', () async {
    final a = await SecureChannel.newKeyPair();
    final b = await SecureChannel.newKeyPair();
    expect(_hex(a.publicKey), isNot(_hex(b.publicKey)));
    expect(a.publicKey.length, 32);
  });

  test('vector cs1 fijo: mismas claves, mismas tramas', () async {
    final v = jsonDecode(
      File('test/mesa/fixtures/cs1_vector.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final x = X25519();
    final host = await x.newKeyPairFromSeed(_unhex(v['hostSeed'] as String));
    final guest = await x.newKeyPairFromSeed(_unhex(v['guestSeed'] as String));
    final hostPub = (await host.extractPublicKey()).bytes;
    final guestPub = (await guest.extractPublicKey()).bytes;
    expect(_hex(hostPub), v['hostPublic']);
    expect(_hex(guestPub), v['guestPublic']);

    final h = await SecureChannel.establish(
      local: host,
      remotePublicKey: guestPub,
      code: v['code'] as String,
      isHost: true,
    );
    final g = await SecureChannel.establish(
      local: guest,
      remotePublicKey: hostPub,
      code: v['code'] as String,
      isHost: false,
    );
    for (final f in (v['frames'] as List).cast<Map<String, dynamic>>()) {
      final from = f['from'] == 'guest' ? g : h;
      final to = f['from'] == 'guest' ? h : g;
      final sealed = await from.seal(utf8.encode(f['plain'] as String));
      expect(_hex(sealed), f['frame']);
      expect(utf8.decode(await to.open(_unhex(f['frame'] as String))), f['plain']);
    }
  });
}
