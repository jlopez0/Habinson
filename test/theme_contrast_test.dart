import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habinson/app/theme.dart';
import 'package:habinson/games/infiltrado/ui/infiltrado_widgets.dart';
import 'package:habinson/games/registry.dart';
import 'package:habinson/games/prompt_deck/game_colors.dart';

double _lum(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  test('brassText y textMuted cumplen 4.5:1 sobre los fondos', () {
    for (final bg in [
      AppColors.background,
      AppColors.surface,
      AppColors.surfaceHigh,
    ]) {
      expect(contrast(AppColors.brassText, bg), greaterThanOrEqualTo(4.5));
      expect(contrast(AppColors.textMuted, bg), greaterThanOrEqualTo(4.5));
    }
  });

  test('titulos de AppBar: Fredoka 700, 22 px, centrados', () {
    final t = buildAppTheme().appBarTheme;
    expect(t.centerTitle, isTrue);
    expect(t.titleTextStyle!.fontFamily, AppFonts.display);
    expect(t.titleTextStyle!.fontSize, kAppBarTitleSize);
    expect(t.titleTextStyle!.fontWeight, FontWeight.w700);
  });

  test('escala de titulos limitada a 1.3', () {
    expect(clampedTitleScaler(const TextScaler.linear(2)).scale(10), 13);
  });

  testWidgets('AppTitle limita la escala a 1.3 con textScaler 2.0', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: AppTitle('Ajustes'),
        ),
      ),
    );
    final t = tester.widget<Text>(find.text('Ajustes'));
    expect(t.textScaler!.scale(10), 13);
  });

  test('numero 1-8 del menu (brassText) legible sobre sus fondos', () {
    for (final bg in [AppColors.surface, AppColors.surfaceHigh]) {
      expect(contrast(AppColors.brassText, bg), greaterThanOrEqualTo(4.5));
    }
  });

  test('texto sobre el panel granate de la Copa (medalGold, paper) >= 4.5:1', () {
    expect(
      contrast(AppColors.medalGold, AppColors.burgundy),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.paper, AppColors.burgundy),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('infiltradoText y mutedText sobre las superficies oscuras', () {
    for (final bg in [
      AppColors.background,
      AppColors.surface,
      AppColors.surfaceHigh,
      AppColors.outline,
    ]) {
      expect(
        contrast(GameColors.infiltradoText, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrast(GameColors.mutedText, bg), greaterThanOrEqualTo(4.5));
    }
  });

  test('tintas sobre papel (infiltradoInk, ink) >= 4.5:1', () {
    for (final c in [
      infiltradoInk,
      infiltradoInkMuted,
      GameColors.ink,
      GameColors.inkMuted,
    ]) {
      expect(contrast(c, AppColors.paper), greaterThanOrEqualTo(4.5));
    }
  });

  test('colores de juego con onPaper sobre papel >= 4.5:1', () {
    for (final c in _gameColors) {
      expect(
        contrast(GameColors.onPaper(c), AppColors.paper),
        greaterThanOrEqualTo(4.5),
        reason: '$c',
      );
    }
  });

  test('tokens de texto y estado sobre las superficies >= 4.5:1', () {
    for (final bg in [
      AppColors.background,
      AppColors.surface,
      AppColors.surfaceHigh,
    ]) {
      for (final fg in [
        AppColors.text,
        AppColors.textMuted,
        AppColors.gold,
        AppColors.brassText,
        AppColors.success,
        AppColors.danger,
      ]) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: '$fg/$bg');
      }
    }
  });

  test('texto del boton relleno (onGold) sobre gold >= 4.5:1', () {
    expect(
      contrast(AppColors.onGold, AppColors.gold),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('texto e icono sobre cada color de juego (onGameColor) >= 4.5:1', () {
    for (final c in _gameColors) {
      expect(
        contrast(onGameColor(c), c),
        greaterThanOrEqualTo(4.5),
        reason: '$c',
      );
    }
    expect(onGameColor(AppColors.gameMostaza), AppColors.onGold);
    expect(onGameColor(AppColors.gameAzul), const Color(0xFFFFFFFF));
  });

  test('color de juego aclarado (gameAccent) legible sobre las superficies', () {
    for (final c in _gameColors) {
      for (final bg in [
        AppColors.background,
        AppColors.surface,
        AppColors.surfaceHigh,
        AppColors.outline,
      ]) {
        expect(
          contrast(gameAccent(c), bg),
          greaterThanOrEqualTo(4.5),
          reason: '$c/$bg',
        );
      }
    }
  });

  test('cada juego lleva el color de su familia del menu (D37)', () {
    const esperado = {
      'carrera': AppColors.gameMostaza,
      'infiltrado': AppColors.gameMostaza,
      'quien-es-mas-probable': AppColors.gameGranate,
      'yo-nunca': AppColors.gameGranate,
      'de-quien-es': AppColors.gameGranate,
      'que-preferirias': AppColors.gameGranate,
      'abecedario': AppColors.gameAzul,
      'trivia': AppColors.gameAzul,
      'geografia': AppColors.gameAzul,
      'cifras': AppColors.gameAzul,
    };
    for (final m in gameModules) {
      expect(m.color, esperado[m.id], reason: m.id);
    }
    expect(gameModules.map((m) => m.id).toSet(), esperado.keys.toSet());
  });
}

const _gameColors = [
  AppColors.gameGranate,
  AppColors.gameAzul,
  AppColors.gameVerde,
  AppColors.gameMostaza,
  AppColors.gameMorado,
];
