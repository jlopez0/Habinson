import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/core/consequences/consequences.dart';
import 'package:habinson/core/consequences/sorbos_flag.dart';
import 'package:habinson/core/settings/app_feedback.dart';
import 'package:habinson/core/settings/settings_controller.dart';
import 'package:habinson/core/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
}

void main() {
  test('por defecto sonido y vibración están activados', () async {
    final c = await _container({});
    addTearDown(c.dispose);
    final s = c.read(settingsProvider);
    expect(s.sound, isTrue);
    expect(s.vibration, isTrue);
  });

  test('se guardan, se recuperan y se propagan a AppFeedback', () async {
    final c = await _container({});
    addTearDown(c.dispose);
    c.read(settingsProvider.notifier)
      ..setSound(false)
      ..setVibration(false);
    expect(AppFeedback.soundEnabled, isFalse);
    expect(AppFeedback.vibrationEnabled, isFalse);

    final prefs = c.read(sharedPreferencesProvider);
    final c2 = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c2.dispose);
    final s = c2.read(settingsProvider);
    expect(s.sound, isFalse);
    expect(s.vibration, isFalse);

    c2.read(settingsProvider.notifier)
      ..setSound(true)
      ..setVibration(true);
  });

  test('sin nada guardado: puntos sin +18, tragos con +18', () async {
    final c = await _container({});
    addTearDown(c.dispose);
    final s = c.read(settingsProvider);
    expect(s.consequenceMode, ConsequenceMode.puntos);
    expect(s.adultConfirmed, isFalse);
    final c2 = await _container({'settings.adultConfirmed.v1': true});
    addTearDown(c2.dispose);
    expect(c2.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
  });

  test('tragos no se activa sin adultConfirmed', () async {
    final c = await _container({});
    addTearDown(c.dispose);
    final n = c.read(settingsProvider.notifier);
    n.setConsequenceMode(ConsequenceMode.tragos);
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
    n.confirmAdult();
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
    n.setConsequenceMode(ConsequenceMode.puntos);
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
    n.setConsequenceMode(ConsequenceMode.tragos);
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
  });

  test('modo y confirmación se persisten', () async {
    final c = await _container({});
    addTearDown(c.dispose);
    c.read(settingsProvider.notifier)
      ..confirmAdult()
      ..setConsequenceMode(ConsequenceMode.puntos);
    final prefs = c.read(sharedPreferencesProvider);
    final c2 = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c2.dispose);
    final s = c2.read(settingsProvider);
    expect(s.adultConfirmed, isTrue);
    expect(s.consequenceMode, ConsequenceMode.puntos);
  });

  group('migración de settings.consequenceMode.v1', () {
    Future<ConsequenceMode> leer(Object? guardado, {required bool adulto}) async {
      final c = await _container({
        'settings.consequenceMode.v1': ?guardado,
        if (adulto) 'settings.adultConfirmed.v1': true,
      });
      addTearDown(c.dispose);
      return c.read(settingsProvider).consequenceMode;
    }

    test('sorbos y retos pasan a tragos con +18', () async {
      expect(await leer('sorbos', adulto: true), ConsequenceMode.tragos);
      expect(await leer('retos', adulto: true), ConsequenceMode.tragos);
    });

    test('sorbos y retos pasan a puntos sin +18', () async {
      expect(await leer('sorbos', adulto: false), ConsequenceMode.puntos);
      expect(await leer('retos', adulto: false), ConsequenceMode.puntos);
    });

    test('puntos se queda aunque haya +18', () async {
      expect(await leer('puntos', adulto: true), ConsequenceMode.puntos);
      expect(await leer('puntos', adulto: false), ConsequenceMode.puntos);
    });

    test('tragos guardado sin +18 es puntos efectivo, sin tocar lo guardado', () async {
      final c = await _container({'settings.consequenceMode.v1': 'tragos'});
      addTearDown(c.dispose);
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
      expect(c.read(sharedPreferencesProvider).get('settings.consequenceMode.v1'), 'tragos');
      c.read(settingsProvider.notifier).confirmAdult();
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.tragos);
    });

    test('valor desconocido se trata como ausente', () async {
      expect(await leer('zzz', adulto: true), ConsequenceMode.tragos);
      expect(await leer('zzz', adulto: false), ConsequenceMode.puntos);
      expect(await leer(5, adulto: true), ConsequenceMode.tragos);
    });

    test('con Sorbos apagado en la compilación el modo efectivo es puntos', () async {
      SharedPreferences.setMockInitialValues({'settings.adultConfirmed.v1': true});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sorbosEnabledProvider.overrideWithValue(false),
      ]);
      addTearDown(c.dispose);
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
      c.read(settingsProvider.notifier).setConsequenceMode(ConsequenceMode.tragos);
      expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
    });
  });

  test('prefs con tipo equivocado no rompen el arranque y dan valores por defecto', () async {
    final c = await _container({
      'settings.sound.v1': 'no',
      'settings.vibration.v1': 3,
      'settings.consequenceMode.v1': 5,
      'settings.adultConfirmed.v1': 'si',
    });
    addTearDown(c.dispose);
    final s = c.read(settingsProvider);
    expect(s.sound, isTrue);
    expect(s.vibration, isTrue);
    expect(s.consequenceMode, ConsequenceMode.puntos);
    expect(s.adultConfirmed, isFalse);
  });

  test('tragos guardado con adultConfirmed de tipo equivocado cae a puntos', () async {
    final c = await _container({
      'settings.consequenceMode.v1': 'tragos',
      'settings.adultConfirmed.v1': 1,
    });
    addTearDown(c.dispose);
    expect(c.read(settingsProvider).consequenceMode, ConsequenceMode.puntos);
  });
}
