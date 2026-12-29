import 'package:flutter/material.dart';

import '../common/light_art.dart';
import '../common/look.dart';
import '../home/feature_art.dart';

/// The picture of what is being waited for, guessed from its name in any of
/// the app's languages.
FeatureArt countdownArt(String name) {
  final text = name.toLowerCase();
  for (final (words, art) in _pictures) {
    if (words.hasMatch(text)) {
      return art;
    }
  }
  return _others[
      text.codeUnits.fold(0, (sum, unit) => sum + unit) % _others.length];
}

/// Whole words, so that Natalie is not Christmas; Japanese has no spaces.
RegExp _any(String words, [String japanese = '']) => RegExp(
    '(?<![\\p{L}])(?:$words)(?![\\p{L}])'
    '${japanese.isEmpty ? '' : '|$japanese'}',
    unicode: true);

final _pictures = <(RegExp, FeatureArt)>[
  (
    _any(
        'birthdays?|b-?day|compleann[oi]|geburtstag|anniversaire|cumple(?:años)?'
            '|verjaardag|anivers[aá]rio',
        '誕生日|バースデー'),
    featureArt['birthday']!,
  ),
  (
    _any(
        'christmas|xmas|natale|weihnacht(?:en)?|heiligabend|no[eë]l|navidad'
            '|kerst(?:mis)?|natal|santa claus|babbo natale|sinterklaas',
        'クリスマス'),
    featureArt['christmasShow']!,
  ),
  (_any('halloween', 'ハロウィン'), featureArt['haunted']!),
  // Before the holidays: a ski trip is not at the sea.
  (
    _any(
        'ski(?:ing)?|snow|mountains?|sci|neve|montagna|settimana bianca|schnee'
            '|berge?|neige|montagne|nieve|montañas?|esquí|sneeuw|bergen|neve'
            '|montanhas?|esqui',
        'スキー|雪|山'),
    const (
      motif: LightMotif.mountains,
      lights: [Color(0xFF8FC8FF), Color(0xFFFFB3C7)],
    ),
  ),
  (
    _any(
        'sea|seaside|beach|holidays?|vacations?|summer|mare|spiaggia|vacanz[ae]'
            '|estate|meer|strand|urlaub|ferien|sommer|mer|plage|vacances|été'
            '|playa|vacaciones|verano|zee|vakantie|zomer|praia|f[ée]rias|verão'
            '|trip|journey|viaggio|gita|reise|ausflug|voyage|viaje|excursión'
            '|reis|uitje|viagem|passeio',
        '海|旅行|夏休み|休み|遠足'),
    const (
      motif: LightMotif.island,
      lights: [Color(0xFFFFB14D), Color(0xFF3FC7C0)],
    ),
  ),
  (
    _any(
        'match|final|game|partita|finale|spiel|endspiel|partido|wedstrijd'
            '|partida|jogo|cup|coppa|pokal|copa|beker|taça',
        '試合|決勝'),
    featureArt['goal']!,
  ),
  (
    _any(
        'concert|show|theat(?:re|er)|play|recital|concerto|spettacolo|teatro'
            '|saggio|konzert|theater|aufführung|théâtre|spectacle|concierto'
            '|espectáculo|toneel|voorstelling|espetáculo',
        'コンサート|発表会|劇'),
    const (
      motif: LightMotif.stage,
      lights: [Color(0xFFFF6FC3), Color(0xFF6FA8FF), Color(0xFFFFD36B)],
    ),
  ),
  (
    _any('easter|pasqua|ostern|pâques|pascua|pasen|páscoa', 'イースター'),
    const (
      motif: LightMotif.eggs,
      lights: [Color(0xFFFF9AC0), Color(0xFFFFE08A), Color(0xFF8FE0C0)],
    ),
  ),
  (
    _any('train|treno|zug|tren|trein|trem', '電車|新幹線'),
    const (
      motif: LightMotif.train,
      lights: [Color(0xFFFFC26B), Color(0xFF6F8CFF)],
    ),
  ),
  (
    _any(
        'wedding|valentine(?:\'?s)?|matrimonio|san valentino|hochzeit'
            '|valentinstag|mariage|saint-valentin|boda|san valentín|bruiloft'
            '|valentijn|casamento',
        '結婚式|バレンタイン'),
    const (
      motif: LightMotif.hearts,
      lights: [Color(0xFFFF6F8E), Color(0xFFFFB3C7)],
    ),
  ),
];

const _others = <FeatureArt>[
  (
    motif: LightMotif.fireworks,
    lights: [Color(0xFFFF6FA8), Color(0xFFFFD36B), Color(0xFF6FA8FF)],
  ),
  (motif: LightMotif.confetti, lights: Look.party),
  (
    motif: LightMotif.lanterns,
    lights: [Color(0xFFFFA24D), Color(0xFFFF6F6F), Color(0xFFFFD36B)],
  ),
  (
    motif: LightMotif.rocket,
    lights: [Color(0xFFFF9A5C), Color(0xFF8C7BFF), Color(0xFF5CC8FF)],
  ),
];
