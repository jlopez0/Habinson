// IP del anfitrion en la red de la mesa (plan §3.3, D31, B4.1). Dart puro.
//
// El codigo de mesa lleva el ultimo octeto de la IP del anfitrion, asi que
// hay que elegir bien su direccion: la de la Wi-Fi o la del punto de acceso
// que crea el propio movil, nunca la de datos moviles, VPN ni interfaces
// virtuales. [elegirDireccionMesa] es pura (se prueba con listas inventadas);
// [detectarDireccionMesa] solo le pasa lo que dice `NetworkInterface.list`.
import 'dart:io';

enum TipoRed { puntoAcceso, wifi, ethernet, otra }

/// Una interfaz de red tal y como la ve el sistema: nombre y direcciones.
class InterfazRed {
  const InterfazRed(this.nombre, this.direcciones);

  final String nombre;
  final List<String> direcciones;
}

/// La direccion elegida para la mesa.
class DireccionMesa {
  const DireccionMesa({
    required this.ip,
    required this.interfaz,
    required this.tipo,
  });

  final String ip;
  final String interfaz;
  final TipoRed tipo;

  /// Ultimo octeto, el que va en el codigo de mesa (1..254).
  int get ultimoOcteto => int.parse(ip.split('.').last);

  @override
  String toString() => 'DireccionMesa($ip, $interfaz, $tipo)';
}

/// IPv4 privada (RFC 1918): 10/8, 172.16/12 o 192.168/16.
bool esPrivadaIPv4(String ip) {
  final p = ip.split('.');
  if (p.length != 4) return false;
  final o = [for (final s in p) int.tryParse(s)];
  if (o.any((x) => x == null || x < 0 || x > 255)) return false;
  final a = o[0]!;
  final b = o[1]!;
  return a == 10 || (a == 172 && b >= 16 && b <= 31) || (a == 192 && b == 168);
}

// Nombres de interfaz que nunca sirven para jugar. Android: rmnet/ccmni
// (datos moviles), tun/ppp (VPN), p2p (Wi-Fi Direct). iOS: pdp_ip (datos),
// utun/ipsec (VPN), awdl/llw (AirDrop). Escritorio: docker, veth, vmnet...
final _descartadas = RegExp(
  r'^(lo|rmnet|ccmni|pdp_ip|v4-rmnet|tun|tap|ppp|utun|ipsec|p2p|awdl|llw|'
  r'docker|veth|br-|virbr|vmnet|vboxnet|vethernet|dummy|ifb|sit|ip6tnl|bt-pan)',
);

// Punto de acceso del movil: Android (ap0, swlan0, softap, wlan1 con hotspot)
// e iOS (bridge100).
final _puntoAcceso = RegExp(r'^(ap\d|swlan|softap|wigig|bridge)');

final _wifi = RegExp(r'^(wlan0|wlan|wifi|wi-fi|en0)|wi-?fi|wireless');

final _ethernet = RegExp(r'^(eth|en\d|ethernet)');

TipoRed _clasificar(String nombre) {
  final n = nombre.toLowerCase();
  if (_puntoAcceso.hasMatch(n)) return TipoRed.puntoAcceso;
  if (_wifi.hasMatch(n)) return TipoRed.wifi;
  if (_ethernet.hasMatch(n)) return TipoRed.ethernet;
  return TipoRed.otra;
}

/// Elige la direccion del anfitrion entre [interfaces], o `null` si no hay
/// ninguna valida. Orden de preferencia: punto de acceso propio (si lo ha
/// encendido es para la mesa), Wi-Fi, Ethernet y, al final, nombres
/// desconocidos. A igualdad, la primera de la lista. Solo IPv4 privada con
/// ultimo octeto entre 1 y 254 (el codigo de mesa no admite otro).
DireccionMesa? elegirDireccionMesa(List<InterfazRed> interfaces) {
  final candidatas = <DireccionMesa>[];
  for (final itf in interfaces) {
    final nombre = itf.nombre.toLowerCase();
    if (_descartadas.hasMatch(nombre)) continue;
    final tipo = _clasificar(itf.nombre);
    for (final ip in itf.direcciones) {
      if (!esPrivadaIPv4(ip)) continue;
      final octeto = int.parse(ip.split('.').last);
      if (octeto < 1 || octeto > 254) continue;
      candidatas.add(DireccionMesa(ip: ip, interfaz: itf.nombre, tipo: tipo));
    }
  }
  if (candidatas.isEmpty) return null;
  // sort de Dart no es estable: se ordena por (rango, posicion).
  final indexadas = [for (var i = 0; i < candidatas.length; i++) (i, candidatas[i])]
    ..sort((a, b) {
      final c = a.$2.tipo.index.compareTo(b.$2.tipo.index);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return indexadas.first.$2;
}

/// Lo que se teclea en la opcion avanzada de unirse: `192.168.1.37` o
/// `192.168.1.37:47322`. Devuelve `null` si no es una IPv4 de mesa (cuatro
/// octetos de 0 a 255, el primero no 0 y el ultimo de 1 a 254) o el puerto no
/// esta entre 1024 y 65535.
({String ip, int? puerto})? leerDireccionTecleada(String texto) {
  final t = texto.trim();
  final m = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(?::(\d{1,5}))?$')
      .firstMatch(t);
  if (m == null) return null;
  final o = [for (var i = 1; i <= 4; i++) int.parse(m[i]!)];
  if (o.any((x) => x > 255) || o[0] == 0 || o[3] < 1 || o[3] > 254) return null;
  int? puerto;
  if (m[5] != null) {
    puerto = int.parse(m[5]!);
    if (puerto < 1024 || puerto > 65535) return null;
  }
  return (ip: o.join('.'), puerto: puerto);
}

/// Lee las interfaces del sistema y elige la direccion de la mesa.
Future<DireccionMesa?> detectarDireccionMesa() async {
  final lista = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLinkLocal: false,
    includeLoopback: false,
  );
  return elegirDireccionMesa([
    for (final i in lista)
      InterfazRed(i.name, [for (final a in i.addresses) a.address]),
  ]);
}
