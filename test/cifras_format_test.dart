// Formato y entrada numerica del juego de cifras (docs/PLAN_MULTIDISPOSITIVO.md,
// 2 base comun y A3.1): es-ES con punto de miles y coma decimal, sin `intl`.
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/games/cifras/cifras_format.dart';

void main() {
  group('formatCifra', () {
    test('agrupa miles con punto', () {
      expect(formatCifra(112729484), '112.729.484');
      expect(formatCifra(1000000), '1.000.000');
      expect(formatCifra(1234), '1.234');
      expect(formatCifra(999), '999');
      expect(formatCifra(0), '0');
    });

    test('usa coma decimal y respeta los decimales del item', () {
      expect(formatCifra(3.5, decimales: 1), '3,5');
      expect(formatCifra(3.5, decimales: 2), '3,50');
      expect(formatCifra(1234.567, decimales: 2), '1.234,57');
      expect(formatCifra(7, decimales: 0), '7');
      expect(formatCifra(7.6, decimales: 0), '8');
      expect(formatCifra(0.05, decimales: 2), '0,05');
    });

    test('un redondeo que sube de decena no pierde el acarreo', () {
      expect(formatCifra(999.996, decimales: 2), '1.000,00');
      expect(formatCifra(999999.5), '1.000.000');
    });

    test('los anios no llevan separador de miles', () {
      expect(formatCifra(1969, anio: true), '1969');
      expect(formatCifra(1969), '1.969');
      expect(formatCifra(2024, anio: true), '2024');
    });

    test('no deja "-0" ni notacion cientifica', () {
      expect(formatCifra(-0.001, decimales: 1), '0,0');
      expect(formatCifra(1e15), '1.000.000.000.000.000');
      expect(formatCifra(-1500), '-1.500');
    });
  });

  group('abreviarCifra', () {
    test('mil, millones y mil millones', () {
      expect(abreviarCifra(12000), '12 mil');
      expect(abreviarCifra(1500000), '1,5 millones');
      expect(abreviarCifra(2000000), '2 millones');
      expect(abreviarCifra(8100000000), '8,1 mil millones');
    });

    test('singular de millon y mil millones', () {
      expect(abreviarCifra(1000000), '1 millón');
      expect(abreviarCifra(1000000000), '1 mil millones');
    });

    test('billones a partir de 10^12', () {
      expect(abreviarCifra(1000000000000), '1 billón');
      expect(abreviarCifra(2500000000000), '2,5 billones');
    });

    test('devuelve null si no procede o perderia informacion', () {
      expect(abreviarCifra(950), isNull);
      expect(abreviarCifra(9999), isNull);
      expect(abreviarCifra(112729484), isNull);
      expect(abreviarCifra(1234567), isNull);
      expect(abreviarCifra(1500000.5), isNull);
    });

    test('admite hasta dos decimales en la mantisa', () {
      expect(abreviarCifra(1250000), '1,25 millones');
      expect(abreviarCifra(10500), '10,5 mil');
    });
  });

  group('parseCifra', () {
    test('enteros y coma decimal', () {
      expect(parseCifra('1969'), 1969);
      expect(parseCifra('3,5'), 3.5);
      expect(parseCifra('0,25'), 0.25);
      expect(parseCifra('  42 '), 42);
    });

    test('el punto de miles se ignora; el punto suelto es decimal', () {
      expect(parseCifra('112.729.484'), 112729484);
      expect(parseCifra('1.500'), 1500);
      expect(parseCifra('1.234,5'), 1234.5);
      expect(parseCifra('2.5'), 2.5);
      expect(parseCifra('1.5'), 1.5);
    });

    test('aplica el multiplicador sin ruido de coma flotante', () {
      expect(parseCifra('1,5', multiplicador: 1e6), 1500000);
      expect(parseCifra('1,1', multiplicador: 1e6), 1100000);
      expect(parseCifra('112', multiplicador: 1e6), 112000000);
      expect(parseCifra('8,1', multiplicador: 1e9), 8100000000);
      expect(parseCifra('0,3', multiplicador: 1e3), 300);
    });

    test('texto no valido da null', () {
      expect(parseCifra(''), isNull);
      expect(parseCifra('   '), isNull);
      expect(parseCifra(','), isNull);
      expect(parseCifra('.'), isNull);
      expect(parseCifra('abc'), isNull);
      expect(parseCifra('1,2,3'), isNull);
      expect(parseCifra('-5'), isNull);
      expect(parseCifra('12a'), isNull);
      expect(parseCifra('1e5'), isNull);
    });

    test('una coma final es valida (se esta tecleando)', () {
      expect(parseCifra('12,'), 12);
    });

    test('multiplicador no valido o resultado desmesurado dan null', () {
      expect(parseCifra('1', multiplicador: 0), isNull);
      expect(parseCifra('1', multiplicador: -1000), isNull);
      expect(parseCifra('999999999', multiplicador: 1e9), isNull);
      expect(parseCifra('1000000', multiplicador: 1e9), 1e15);
    });
  });

  group('limitarEntrada', () {
    test('solo digitos y una coma', () {
      expect(limitarEntrada('12a3', maxDecimales: 0), '123');
      expect(limitarEntrada('1,2,3', maxDecimales: 3), '1,23');
      expect(limitarEntrada('1.5', maxDecimales: 2), '1,5');
    });

    test('quita ceros a la izquierda y completa la coma inicial', () {
      expect(limitarEntrada('007', maxDecimales: 0), '7');
      expect(limitarEntrada('0', maxDecimales: 0), '0');
      expect(limitarEntrada('00', maxDecimales: 0), '0');
      expect(limitarEntrada(',5', maxDecimales: 2), '0,5');
    });

    test('recorta los decimales al maximo y quita la coma si no cabe', () {
      expect(limitarEntrada('1,234', maxDecimales: 2), '1,23');
      expect(limitarEntrada('1,5', maxDecimales: 0), '1');
      expect(limitarEntrada('1,', maxDecimales: 0), '1');
      expect(limitarEntrada('1,', maxDecimales: 1), '1,');
    });

    test('recorta la parte entera al maximo de digitos', () {
      expect(
        limitarEntrada('1234567890', maxDecimales: 0, maxEnteros: 9),
        '123456789',
      );
    });
  });

  group('formatearEntrada', () {
    test('agrupa lo tecleado conservando coma y ceros finales', () {
      expect(formatearEntrada('1234567'), '1.234.567');
      expect(formatearEntrada('1234,50'), '1.234,50');
      expect(formatearEntrada('12,'), '12,');
      expect(formatearEntrada('0,0'), '0,0');
      expect(formatearEntrada(''), '');
    });

    test('anio: sin agrupar', () {
      expect(formatearEntrada('1969', anio: true), '1969');
    });
  });

  group('CifraMultiplicador', () {
    test('valores y etiquetas', () {
      expect(CifraMultiplicador.unidad.factor, 1);
      expect(CifraMultiplicador.mil.factor, 1e3);
      expect(CifraMultiplicador.millon.factor, 1e6);
      expect(CifraMultiplicador.milMillones.factor, 1e9);
      expect(CifraMultiplicador.mil.etiqueta, 'mil');
      expect(CifraMultiplicador.millon.etiqueta, 'millón');
      expect(CifraMultiplicador.milMillones.etiqueta, 'mil millones');
    });
  });
}
