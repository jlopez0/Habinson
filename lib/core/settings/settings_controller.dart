import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../consequences/consequences.dart';
import '../consequences/sorbos_flag.dart';
import '../storage.dart';
import 'app_feedback.dart';

class AppSettings {
  const AppSettings({
    this.sound = true,
    this.vibration = true,
    this.consequenceMode = ConsequenceMode.puntos,
    this.adultConfirmed = false,
  });

  final bool sound;
  final bool vibration;
  final ConsequenceMode consequenceMode;
  final bool adultConfirmed;

  AppSettings copyWith({
    bool? sound,
    bool? vibration,
    ConsequenceMode? consequenceMode,
    bool? adultConfirmed,
  }) => AppSettings(
    sound: sound ?? this.sound,
    vibration: vibration ?? this.vibration,
    consequenceMode: consequenceMode ?? this.consequenceMode,
    adultConfirmed: adultConfirmed ?? this.adultConfirmed,
  );
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  static const _soundKey = 'settings.sound.v1';
  static const _vibrationKey = 'settings.vibration.v1';
  static const _modeKey = 'settings.consequenceMode.v1';
  static const _adultKey = 'settings.adultConfirmed.v1';

  @override
  AppSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final s = AppSettings(
      sound: _readBool(prefs.get(_soundKey), true),
      vibration: _readBool(prefs.get(_vibrationKey), true),
      consequenceMode: _effectiveMode(_readAdult()),
      adultConfirmed: _readAdult(),
    );
    _sync(s);
    return s;
  }

  bool _readAdult() =>
      _readBool(ref.read(sharedPreferencesProvider).get(_adultKey), false);

  /// Modo efectivo a partir de lo guardado (con migración de los valores antiguos):
  /// `puntos` se queda; `tragos`, `sorbos`, `retos`, ausente o desconocido valen `tragos`.
  /// Sin +18 confirmado (o en una compilación sin Tragos) el modo efectivo es siempre
  /// `puntos`; lo guardado no se toca.
  ConsequenceMode _effectiveMode(bool adult) {
    final raw = ref.read(sharedPreferencesProvider).get(_modeKey);
    final stored = raw is String ? raw : null;
    if (stored == ConsequenceMode.puntos.name) return ConsequenceMode.puntos;
    return adult && _sorbosEnabled
        ? ConsequenceMode.tragos
        : ConsequenceMode.puntos;
  }

  // Tolerante: una clave con otro tipo (prefs corruptas) devuelve el valor por defecto.
  static bool _readBool(Object? v, bool fallback) => v is bool ? v : fallback;

  void setSound(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_soundKey, value);
    state = state.copyWith(sound: value);
    _sync(state);
  }

  void setVibration(bool value) {
    ref.read(sharedPreferencesProvider).setBool(_vibrationKey, value);
    state = state.copyWith(vibration: value);
    _sync(state);
  }

  bool get _sorbosEnabled => ref.read(sorbosEnabledProvider);

  /// No hace nada si se pide `tragos` sin haber confirmado la edad (`adultConfirmed`)
  /// o en una compilación sin Tragos.
  void setConsequenceMode(ConsequenceMode mode) {
    if (mode == ConsequenceMode.tragos &&
        (!state.adultConfirmed || !_sorbosEnabled)) {
      return;
    }
    ref.read(sharedPreferencesProvider).setString(_modeKey, mode.name);
    state = state.copyWith(consequenceMode: mode);
  }

  /// Registra que el usuario confirmó ser mayor de edad (diálogo +18). Persistente.
  /// El modo efectivo se recalcula con lo guardado (p. ej. `tragos` o ausente).
  void confirmAdult() {
    ref.read(sharedPreferencesProvider).setBool(_adultKey, true);
    state = state.copyWith(
      adultConfirmed: true,
      consequenceMode: _effectiveMode(true),
    );
  }

  void _sync(AppSettings s) {
    AppFeedback.soundEnabled = s.sound;
    AppFeedback.vibrationEnabled = s.vibration;
  }
}
