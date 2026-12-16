import 'package:material_ui/material_ui.dart';

/// Paleta "Tablero de color" (D36): fondo neutro oscuro con primarios oscuros
/// (granate, azul, verde, mostaza y morado) como color de cada juego.
abstract final class AppColors {
  static const background = Color(0xFF17171A);
  static const surface = Color(0xFF222226);
  static const surfaceHigh = Color(0xFF2C2C32);
  static const outline = Color(0xFF3A3A42);

  /// Acento principal: mostaza.
  static const gold = Color(0xFFD9A21B);

  /// Texto sobre relleno `gold` (boton relleno).
  static const onGold = Color(0xFF231800);
  static const text = Color(0xFFF6F1E3);
  static const textMuted = Color(0xFFB8B4A6);
  static const danger = Color(0xFFE76D7A);
  static const success = Color(0xFF31A670);

  static const brass = Color(0xFFA87A12);

  /// Mostaza claro para TEXTO sobre fondos oscuros (>= 4.5:1 sobre
  /// background, surface y surfaceHigh). `brass` queda para bordes y
  /// rellenos: como texto no llega al contraste.
  static const brassText = Color(0xFFE3B23C);

  static const paper = Color(0xFFF3EFE0);
  static const burgundy = Color(0xFF8E2434);
  static const medalGold = Color(0xFFE8B84A);
  static const medalSilver = Color(0xFFC9D1CC);
  static const medalBronze = Color(0xFFC98B5A);

  // Colores por juego: cinco primarios oscuros. Texto e icono sobre ellos con
  // [onGameColor] (blanco, salvo sobre mostaza).
  static const gameGranate = Color(0xFF8E2434);
  static const gameAzul = Color(0xFF2349A6);
  static const gameVerde = Color(0xFF1F7A4F);
  static const gameMostaza = Color(0xFFD9A21B);
  static const gameMorado = Color(0xFF6A4C93);

  // Versiones claras de los colores de juego para texto, iconos y bordes finos
  // sobre las superficies oscuras (>= 4.5:1 sobre background, surface, surfaceHigh
  // y outline). El mostaza ya cumple por si solo.
  static const gameGranateClaro = Color(0xFFE4939F);
  static const gameAzulClaro = Color(0xFF8FA9E7);
  static const gameVerdeClaro = Color(0xFF31C17D);
  static const gameMoradoClaro = Color(0xFFB5A2CF);
}

/// Color de texto o icono sobre un relleno de [AppColors] de juego: blanco,
/// salvo sobre mostaza (tinta oscura). Todos >= 4.5:1.
Color onGameColor(Color game) =>
    game.computeLuminance() > 0.3 ? AppColors.onGold : const Color(0xFFFFFFFF);

/// Version clara de un color de juego para TEXTO, iconos y bordes finos sobre
/// las superficies oscuras (>= 4.5:1). Los primarios oscuros como relleno no
/// llegan a ese contraste.
Color gameAccent(Color game) {
  if (game == AppColors.gameGranate) return AppColors.gameGranateClaro;
  if (game == AppColors.gameAzul) return AppColors.gameAzulClaro;
  if (game == AppColors.gameVerde) return AppColors.gameVerdeClaro;
  if (game == AppColors.gameMorado) return AppColors.gameMoradoClaro;
  return game;
}

/// Familias tipográficas empaquetadas en `assets/fonts/`.
const double kAppBarTitleSize = 22;
const double kTitleMaxScale = 1.3;

TextScaler clampedTitleScaler(TextScaler s) =>
    s.clamp(maxScaleFactor: kTitleMaxScale);

/// Titulo de AppBar: hereda el estilo del tema y limita la escala del texto
/// del sistema a [kTitleMaxScale]. Usar en TODOS los `AppBar.title`.
class AppTitle extends StatelessWidget {
  const AppTitle(this.text, {super.key});

  final String text;

  /// Un título largo ("Carrera de caballos") con letra grande no cabe entre los iconos
  /// de la barra: se reduce lo justo en vez de cortarse con puntos suspensivos.
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      textScaler: clampedTitleScaler(MediaQuery.textScalerOf(context)),
    ),
  );
}

abstract final class AppFonts {
  /// Redondeada y gruesa (Fredoka, variable). Títulos y cifras, peso 700.
  static const display = 'Fredoka';

  /// Texto e interfaz (variable 300-900).
  static const body = 'Figtree';
}

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.gold,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppColors.gold,
        onPrimary: AppColors.onGold,
        secondary: AppColors.success,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        surfaceContainerHighest: AppColors.surfaceHigh,
        outline: AppColors.outline,
        error: AppColors.danger,
      );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppFonts.body,
  );
  final bodyTheme = base.textTheme.apply(
    fontFamily: AppFonts.body,
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  );
  TextStyle? slab(TextStyle? s) =>
      s?.copyWith(fontFamily: AppFonts.display, fontWeight: FontWeight.w700);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.display,
        fontWeight: FontWeight.w700,
        fontSize: kAppBarTitleSize,
        color: AppColors.text,
      ),
    ),
    textTheme: bodyTheme.copyWith(
      displayLarge: slab(bodyTheme.displayLarge),
      displayMedium: slab(bodyTheme.displayMedium),
      displaySmall: slab(bodyTheme.displaySmall),
      headlineLarge: slab(bodyTheme.headlineLarge),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.outline),
        shape: const StadiumBorder(),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.surfaceHigh,
      checkmarkColor: AppColors.gold,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.outline,
          width: states.contains(WidgetState.selected) ? 1.5 : 1,
        ),
      ),
      shape: const StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.gold
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onGold
              : AppColors.text,
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: AppColors.outline),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.outline),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
