
import '../core/consequences/consequences.dart';
import 'cifras/cifras_module.dart';
import 'de_quien_es/de_quien_es_module.dart';
import 'game_module.dart';
import 'geography/geography_module.dart';
import 'horse_race/horse_race_module.dart';
import 'infiltrado/infiltrado_module.dart';
import 'prompt_deck/prompt_deck_module.dart';
import 'abecedario/abecedario_module.dart';
import 'trivia/trivia_module.dart';
import '../app/theme.dart';

/// Juegos disponibles, en el orden en que aparecen en el menú: la Carrera siempre
/// la primera, luego los de previa (sin preparación) y después los que piden más puesta en marcha.
const List<GameModule> gameModules = [
  HorseRaceModule(),
  PromptDeckModule(
    id: 'quien-es-mas-probable',
    title: '¿Quién es más probable?',
    subtitle: 'Señalad sin piedad',
    color: AppColors.gameGranate,
    contentAsset: 'assets/content/es/quien_es_mas_probable.json',
    style: PromptCardStyle.question,
    rule: 'A la de tres, todos señalan. Al más señalado le toca lo que diga la carta',
    payMode: PromptPayMode.stake,
  ),
  PromptDeckModule(
    id: 'yo-nunca',
    title: 'Yo nunca',
    subtitle: 'Aquí se confiesa todo',
    color: AppColors.gameGranate,
    contentAsset: 'assets/content/es/yo_nunca.json',
    style: PromptCardStyle.statement,
    prefix: 'Yo nunca',
    rule: 'Quien lo haya hecho, que lo confiese',
    payMode: PromptPayMode.fixed,
    rounds: 20,
  ),
  InfiltradoModule(),
  DeQuienEsModule(),
  PromptDeckModule(
    id: 'que-preferirias',
    title: '¿Qué preferirías?',
    subtitle: 'Dos opciones, ninguna buena',
    color: AppColors.gameGranate,
    contentAsset: 'assets/content/es/que_preferirias.json',
    style: PromptCardStyle.choice,
    rule: 'A la de tres, todos eligen. Defended vuestra elección',
  ),
  AbecedarioModule(),
  TriviaModule(),
  GeographyModule(),
  CifrasModule(),
];

/// Juegos que se ofrecen con el modo de consecuencias [mode], en el mismo orden. Hoy es
/// siempre la lista completa. [modules] solo se cambia en los tests.
List<GameModule> gamesFor(
  ConsequenceMode mode, {
  List<GameModule> modules = gameModules,
}) => [
  for (final g in modules)
    if (g.availableIn(mode)) g,
];
