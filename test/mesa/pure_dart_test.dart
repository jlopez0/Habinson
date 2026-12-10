import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// El nucleo de la Mesa debe ser Dart puro para poder probarlo con
/// `tools/dart_test_puro.ps1` (sin Flutter). Ningun archivo puro importa
/// `package:flutter` ni `dart:ui`.
void main() {
  test('los archivos puros no importan package:flutter', () {
    final raices = [
      'lib/core/mesa',
      'lib/core/consequences/consequences.dart',
      'lib/games/cifras/cifras_data.dart',
      'lib/games/cifras/domain',
      'lib/games/infiltrado/domain',
      'lib/games/infiltrado/mesa',
    ];
    const excluidos = {'mesa_controller.dart', 'mesa_flag.dart'};
    final prohibido = RegExp(
      r'''^\s*(import|export)\s+['"](package:flutter[/'"]|dart:ui)''',
      multiLine: true,
    );

    final archivos = <File>[];
    for (final r in raices) {
      final tipo = FileSystemEntity.typeSync(r);
      if (tipo == FileSystemEntityType.file) {
        archivos.add(File(r));
      } else if (tipo == FileSystemEntityType.directory) {
        archivos.addAll(
          Directory(r).listSync(recursive: true).whereType<File>(),
        );
      }
    }

    final malos = <String>[];
    for (final f in archivos) {
      final ruta = f.path.replaceAll(r'\', '/');
      if (!ruta.endsWith('.dart')) continue;
      if (ruta.contains('/ui/')) continue;
      if (excluidos.contains(ruta.split('/').last)) continue;
      if (prohibido.hasMatch(f.readAsStringSync())) malos.add(ruta);
    }
    expect(malos, isEmpty, reason: 'importan Flutter: $malos');
  });
}
