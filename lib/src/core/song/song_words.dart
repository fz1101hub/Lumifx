import '../text_fold.dart';

/// What a song can speak of that lights can show.
enum SongThing {
  fire(3),
  storm(3),
  rain(3),
  snow(3),
  sun(3),
  moon(3),
  stars(3),
  rainbow(4),
  fireworks(4),
  diamond(3),
  sea(3),
  sky(2),
  wind(2),
  flowers(2),
  night(2),
  light(2),
  dance(2),
  heart(1),
  red(3),
  yellow(3),
  green(3),
  blue(3),
  pink(3),
  purple(3),
  white(3),
  gold(3);

  const SongThing(this.weight);

  /// How much it says: love is in every song, a rainbow in few.
  final int weight;

  bool get isColour => index >= red.index;
}

/// The words for them in the app's languages, without accents, as they are
/// sung. A star stands for any ending. `a+b` is said in that order.
/// Words that mean something else as often as not (the German "weiß", the
/// Spanish "llama") are left out: better no light than a wrong one.
const _words = <String, Map<SongThing, String>>{
  'en': {
    SongThing.fire: 'fire fires flame flames burn burns burning burnin burned '
        'burnt blaze blazing wildfire ember embers inferno bonfire',
    SongThing.storm: 'lightning thunder thunders thunderstorm thunderstruck '
        'storm storms stormy hurricane',
    SongThing.rain: 'rain rains raining rainy rained raindrop raindrops',
    SongThing.snow: 'snow snows snowing snowy snowflake* snowman ice icy '
        'frozen frost frosty',
    SongThing.sun: 'sun sunshine sunlight sunrise sunset sunny sunlit dawn '
        'daylight',
    SongThing.moon: 'moon moonlight moonlit',
    SongThing.stars: 'star stars starlight starry twinkle twinkling',
    SongThing.rainbow: 'rainbow rainbows',
    SongThing.fireworks: 'firework fireworks',
    SongThing.diamond: 'diamond diamonds',
    SongThing.sea: 'sea seas ocean oceans wave waves tide tides shore beach',
    SongThing.sky: 'sky skies heaven heavens',
    SongThing.wind: 'wind winds breeze',
    SongThing.flowers: 'flower flowers rose roses daisy daisies blossom*',
    SongThing.night: 'night nights midnight dark darkness shadow shadows '
        'black',
    SongThing.light: 'light lights shine shines shining bright brighter glow '
        'glowing sparkle sparkling spotlight neon',
    SongThing.dance: 'dance dances dancing dancin danced dancefloor party '
        'disco',
    SongThing.heart: 'heart hearts heartbeat love loves loving lover lovers',
    SongThing.red: 'red',
    SongThing.yellow: 'yellow',
    SongThing.green: 'green',
    SongThing.blue: 'blue',
    SongThing.pink: 'pink',
    SongThing.purple: 'purple violet',
    SongThing.white: 'white',
    SongThing.gold: 'gold golden',
  },
  'it': {
    SongThing.fire: 'fuoco fuochi fiamma fiamme brucia bruci brucio bruciamo '
        'bruciano bruciare bruciando bruciato bruciata brucera incendio '
        'incendi arde ardere falo',
    SongThing.storm: 'fulmine fulmini lampo lampi tuono tuoni tempesta '
        'tempeste temporale temporali saetta saette',
    SongThing.rain: 'pioggia piogge piove pioveva piovera piovere piovesse '
        'diluvio',
    SongThing.snow: 'neve nevica nevicava nevicare nevichera ghiaccio '
        'ghiacci gelo',
    SongThing.sun: 'sole alba albe tramonto tramonti',
    SongThing.moon: 'luna lune',
    SongThing.stars: 'stella stelle stellato stellata',
    SongThing.rainbow: 'arcobaleno arcobaleni',
    SongThing.fireworks: "fuochi+d+artificio fuochi+artificiali",
    SongThing.diamond: 'diamante diamanti',
    SongThing.sea: 'mare mari onda onde oceano oceani spiaggia spiagge',
    SongThing.sky: 'cielo cieli',
    SongThing.wind: 'vento',
    SongThing.flowers: 'fiore fiori rose margherite',
    SongThing.night: 'notte notti buio oscurita mezzanotte ombra ombre nero '
        'nera neri nere',
    SongThing.light: 'luce luci brilla brilli brillano brillare brillava '
        'splende splendi splendono splendere illumina illumini',
    SongThing.dance: 'balla balli ballo ballare ballando balliamo ballano '
        'ballero danza danzare danzando festa feste discoteca',
    SongThing.heart: 'cuore cuori batticuore amore amori innamorato '
        'innamorata innamorati',
    SongThing.red: 'rosso rossa rossi rosse',
    SongThing.yellow: 'giallo gialla gialli gialle',
    SongThing.green: 'verde verdi',
    SongThing.blue: 'blu azzurro azzurra azzurri azzurre celeste',
    SongThing.pink: 'rosa',
    SongThing.purple: 'viola',
    SongThing.white: 'bianco bianca bianchi bianche',
    SongThing.gold: 'oro dorato dorata dorati dorate',
  },
  'de': {
    SongThing.fire: 'feuer flamme flammen brennt brennen brenne brennend* '
        'verbrennt glut lichterloh',
    SongThing.storm: 'blitz blitze donner donnert gewitter sturm sturme',
    SongThing.rain: 'regen regnet regentropfen',
    SongThing.snow: 'schnee schneit schneeflocke* schneemann eis',
    SongThing.sun: 'sonne sonnen* morgenrot',
    SongThing.moon: 'mond mondlicht mondschein',
    SongThing.stars: 'stern sterne sternen sternenhimmel sternlein',
    SongThing.rainbow: 'regenbogen',
    SongThing.fireworks: 'feuerwerk',
    SongThing.diamond: 'diamant diamanten',
    SongThing.sea: 'meer meere welle wellen ozean ozeane strand',
    SongThing.sky: 'himmel',
    SongThing.wind: 'wind winde',
    SongThing.flowers: 'blume blumen rosen bluten blumelein',
    SongThing.night: 'nacht nachte dunkel dunkelheit dunkeln mitternacht '
        'schatten schwarz schwarze schwarzen',
    SongThing.light: 'licht lichter leuchte leuchten leuchtet strahlt '
        'strahlen scheint funkeln funkelt glitzer*',
    SongThing.dance: 'tanz tanze tanzen tanzt party feiern disco',
    SongThing.heart: 'herz herzen herzschlag liebe verliebt',
    SongThing.red: 'rot rote roten roter rotes',
    SongThing.yellow: 'gelb gelbe gelben gelber gelbes',
    SongThing.green: 'grun grune grunen gruner grunes',
    SongThing.blue: 'blau blaue blauen blauer blaues',
    SongThing.pink: 'rosa pink',
    SongThing.purple: 'lila violett',
    SongThing.white: 'weise weisen weiser weises schneeweis*',
    SongThing.gold: 'gold golden goldene goldenen goldener',
  },
  'fr': {
    SongThing.fire: 'feu flamme flammes brule bruler brulent brulant '
        'brulante incendie braise braises',
    SongThing.storm: 'foudre tonnerre eclair eclairs orage orages tempete '
        'tempetes',
    SongThing.rain: 'pluie pluies pleut pleuvait pleuvoir pleuvra',
    SongThing.snow: 'neige neiges glace flocon flocons',
    SongThing.sun: 'soleil soleils aube crepuscule',
    SongThing.moon: 'lune',
    SongThing.stars: 'etoile etoiles etoilee',
    SongThing.rainbow: 'arc+en+ciel',
    SongThing.fireworks: "feu+d+artifice feux+d+artifice",
    SongThing.diamond: 'diamant diamants',
    SongThing.sea: 'mer mers vague vagues ocean oceans plage plages',
    SongThing.sky: 'ciel cieux',
    SongThing.wind: 'vent vents',
    SongThing.flowers: 'fleur fleurs roses',
    SongThing.night: 'nuit nuits noir noire noirs obscurite sombre minuit '
        'ombre ombres',
    SongThing.light: 'lumiere lumieres brille brilles brillent briller '
        'brillant lueur lueurs',
    SongThing.dance: 'danse danser danses dansent dansons dansant fete fetes',
    SongThing.heart: 'cœur cœurs coeur coeurs amour amours amoureux '
        'amoureuse',
    SongThing.red: 'rouge rouges',
    SongThing.yellow: 'jaune jaunes',
    SongThing.green: 'vert verte verts vertes',
    SongThing.blue: 'bleu bleue bleus bleues azur',
    SongThing.pink: 'rose',
    SongThing.purple: 'violet violette violets mauve',
    SongThing.white: 'blanc blanche blancs blanches',
    SongThing.gold: 'd+or dore doree dores',
  },
  'es': {
    SongThing.fire: 'fuego fuegos arde arden arder ardiendo quema queman '
        'quemar quemando incendio hoguera candela',
    SongThing.storm: 'rayo rayos trueno truenos tormenta tormentas '
        'relampago relampagos tempestad huracan',
    SongThing.rain: 'lluvia lluvias llueve llover lloviendo aguacero',
    SongThing.snow: 'nieve nieves nieva hielo',
    SongThing.sun: 'sol soles amanecer atardecer',
    SongThing.moon: 'luna lunas',
    SongThing.stars: 'estrella estrellas',
    SongThing.rainbow: 'arcoiris arco+iris',
    SongThing.fireworks: 'fuegos+artificiales',
    SongThing.diamond: 'diamante diamantes',
    SongThing.sea: 'mar mares ola olas oceano oceanos playa playas',
    SongThing.sky: 'cielo cielos',
    SongThing.wind: 'viento vientos brisa',
    SongThing.flowers: 'flor flores rosas',
    SongThing.night: 'noche noches oscuro oscura oscuridad medianoche '
        'sombra sombras negro negra negros negras',
    SongThing.light: 'luz luces brilla brillas brillan brillar brillando',
    SongThing.dance: 'baila bailas bailar bailando baile bailes bailamos '
        'bailan bailemos fiesta fiestas danza',
    SongThing.heart: 'corazon corazones amor amores enamorado enamorada '
        'enamorao',
    SongThing.red: 'rojo roja rojos rojas',
    SongThing.yellow: 'amarillo amarilla amarillos amarillas',
    SongThing.green: 'verde verdes',
    SongThing.blue: 'azul azules',
    SongThing.pink: 'rosa rosado rosada',
    SongThing.purple: 'morado morada morados moradas violeta purpura',
    SongThing.white: 'blanco blanca blancos blancas',
    SongThing.gold: 'oro dorado dorada dorados doradas',
  },
  'nl': {
    SongThing.fire: 'vuur vlam vlammen brand branden brandt brandend',
    SongThing.storm: 'bliksem donder dondert onweer storm stormen',
    SongThing.rain: 'regen regent regenen regendruppels',
    SongThing.snow: 'sneeuw sneeuwt sneeuwvlok* ijs',
    SongThing.sun: 'zon zonneschijn zonlicht zonsopgang zonsondergang '
        'zonnestralen',
    SongThing.moon: 'maan maanlicht',
    SongThing.stars: 'ster sterren sterrenhemel sterretje',
    SongThing.rainbow: 'regenboog',
    SongThing.fireworks: 'vuurwerk',
    SongThing.diamond: 'diamant diamanten',
    SongThing.sea: 'zee zeeen golf golven oceaan strand',
    SongThing.sky: 'hemel lucht',
    SongThing.wind: 'wind',
    SongThing.flowers: 'bloem bloemen rozen',
    SongThing.night: 'nacht nachten donker duisternis middernacht schaduw '
        'zwart zwarte',
    SongThing.light: 'licht lichten lichtjes schijnt schijnen straalt '
        'stralen stralend',
    SongThing.dance: 'dans dansen danst danste dansvloer feest feestje',
    SongThing.heart: 'hart harten liefde verliefd',
    SongThing.red: 'rood rode',
    SongThing.yellow: 'geel gele',
    SongThing.green: 'groen groene',
    SongThing.blue: 'blauw blauwe',
    SongThing.pink: 'roze',
    SongThing.purple: 'paars paarse',
    SongThing.white: 'wit witte',
    SongThing.gold: 'goud gouden',
  },
  'pt': {
    SongThing.fire: 'fogo fogueira queima queimar queimando arde incendio '
        'brasa',
    SongThing.storm: 'raio raios trovao trovoes tempestade tempestades '
        'relampago relampagos temporal furacao',
    SongThing.rain: 'chuva chuvas chove chover chovendo choveu',
    SongThing.snow: 'neve gelo',
    SongThing.sun: 'sol amanhecer alvorada entardecer',
    SongThing.moon: 'lua luas luar',
    SongThing.stars: 'estrela estrelas',
    SongThing.rainbow: 'arco+iris',
    SongThing.fireworks: 'fogos+de+artificio',
    SongThing.diamond: 'diamante diamantes',
    SongThing.sea: 'mar mares onda ondas oceano oceanos praia praias',
    SongThing.sky: 'ceu ceus',
    SongThing.wind: 'vento ventos brisa',
    SongThing.flowers: 'flor flores rosas',
    SongThing.night: 'noite noites escuro escura escuridao sombra sombras '
        'preto preta',
    SongThing.light: 'luz luzes brilha brilham brilhar brilho brilhando',
    SongThing.dance: 'danca dancar dancando dance festa festas baile bailes',
    SongThing.heart: 'coracao coracoes amor amores apaixonado apaixonada',
    SongThing.red: 'vermelho vermelha vermelhos vermelhas',
    SongThing.yellow: 'amarelo amarela amarelos amarelas',
    SongThing.green: 'verde verdes',
    SongThing.blue: 'azul azuis',
    SongThing.pink: 'rosa',
    SongThing.purple: 'roxo roxa roxos roxas',
    SongThing.white: 'branco branca brancos brancas',
    SongThing.gold: 'ouro dourado dourada dourados douradas',
  },
};

/// In Japanese, where no space parts the words: found anywhere, the longer
/// first (花火 are fireworks, not a flower and a fire).
const _japanese = <(String, SongThing)>[
  ('花火', SongThing.fireworks),
  ('夕焼け', SongThing.sun),
  ('パーティ', SongThing.dance),
  ('ピンク', SongThing.pink),
  ('ダイヤ', SongThing.diamond),
  ('ダンス', SongThing.dance),
  ('ハート', SongThing.heart),
  ('スター', SongThing.stars),
  ('稲妻', SongThing.storm),
  ('太陽', SongThing.sun),
  ('朝日', SongThing.sun),
  ('夕日', SongThing.sun),
  ('桃色', SongThing.pink),
  ('金色', SongThing.gold),
  ('黄金', SongThing.gold),
  ('黄色', SongThing.yellow),
  ('燃え', SongThing.fire),
  ('炎', SongThing.fire),
  ('火', SongThing.fire),
  ('雷', SongThing.storm),
  ('嵐', SongThing.storm),
  ('雨', SongThing.rain),
  ('雪', SongThing.snow),
  ('氷', SongThing.snow),
  ('星', SongThing.stars),
  ('月', SongThing.moon),
  ('虹', SongThing.rainbow),
  ('海', SongThing.sea),
  ('波', SongThing.sea),
  ('渚', SongThing.sea),
  ('空', SongThing.sky),
  ('風', SongThing.wind),
  ('花', SongThing.flowers),
  ('桜', SongThing.flowers),
  ('夜', SongThing.night),
  ('闇', SongThing.night),
  ('光', SongThing.light),
  ('輝', SongThing.light),
  ('踊', SongThing.dance),
  ('愛', SongThing.heart),
  ('恋', SongThing.heart),
  ('赤', SongThing.red),
  ('緑', SongThing.green),
  ('青', SongThing.blue),
  ('紫', SongThing.purple),
  ('白', SongThing.white),
];

/// Days and months, where 火 and 月 are no fire and no moon; 空 alone is
/// the sky, but not in 空気 (air) or 空っぽ (empty).
final _notJapanese = RegExp('[月火]曜|[0-9０-９一二三四五六七八九十何今先来毎]月|空[気っ港]|花嫁|面白');

final _kana = RegExp('[぀-ヿ]');
final _token = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

/// Small words each language has and the others do not, to tell which one
/// a song is in.
const _telling = <String, String>{
  'en': 'the and you your my to of that this what with for have don just are '
      'they when it im its was she he we',
  'it': 'che non gli sono piu perche questo questa nel nella della anche ho '
      'hai ci quello tutto mio mia tuo tua di io cosi',
  'de': 'und ich nicht du der ist ein eine mit auf dich mich wir sie dir mir '
      'wie auch noch wenn fur',
  'fr': 'je les des est pas et dans pour sur moi toi mon avec vous nous qui '
      'elle suis tout ne ca cest',
  'es': 'el los las una y yo pero muy estoy eres quiero cuando porque es soy '
      'hay conmigo contigo esta',
  'nl': 'ik het een niet dat van jij mij voor maar zijn ook nog wat als met '
      'op wij naar heb ben',
  'pt': 'nao voce eu uma um com pra meu minha seu muito tao isso essa ela '
      'dos das foi vou em',
};

final _tellingSets = {
  for (final MapEntry(:key, :value) in _telling.entries)
    key: value.split(' ').toSet(),
};

/// Which of the app's languages [text] is in, the first one most: a song
/// may well be in two. `ja` for Japanese. English when nothing tells.
List<String> languagesOf(String text) {
  final counts = <String, int>{};
  for (final m in _token.allMatches(foldForSearch(text))) {
    final word = m[0]!;
    for (final MapEntry(:key, :value) in _tellingSets.entries) {
      if (value.contains(word)) {
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
  }
  final order = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  final most = order.isEmpty ? 0 : counts[order.first]!;
  return [
    if (_kana.allMatches(text).length >= 5) 'ja',
    for (final language in order)
      if (counts[language]! >= 3 && counts[language]! * 4 >= most) language,
    if (most < 3 && !_kana.hasMatch(text)) 'en',
  ];
}

class _Lexicon {
  _Lexicon(Map<SongThing, String> words) {
    words.forEach((thing, list) {
      for (final word in list.split(' ')) {
        if (word.contains('+')) {
          phrases.add((word.split('+'), thing));
        } else if (word.endsWith('*')) {
          starts.add((word.substring(0, word.length - 1), thing));
        } else {
          whole[word] = thing;
        }
      }
    });
  }

  final whole = <String, SongThing>{};
  final starts = <(String, SongThing)>[];
  final phrases = <(List<String>, SongThing)>[];
}

final _lexicons = <String, _Lexicon>{};

/// What [line] speaks of and the place of each word in it, in [languages].
List<(int, SongThing)> thingsIn(String line, Iterable<String> languages) {
  final found = <(int, SongThing)>[];
  final taken = <int>{};
  final folded = foldForSearch(line);
  final tokens = _token.allMatches(folded).toList();
  for (final language in languages) {
    if (language == 'ja') {
      found.addAll(_japaneseIn(line));
      continue;
    }
    final words = _words[language];
    if (words == null) {
      continue;
    }
    final lexicon = _lexicons[language] ??= _Lexicon(words);
    for (final (phrase, thing) in lexicon.phrases) {
      for (var i = 0; i + phrase.length <= tokens.length; i++) {
        final here = [for (var k = 0; k < phrase.length; k++) i + k];
        if (here.every((k) => tokens[k][0] == phrase[k - i]) &&
            !here.any(taken.contains)) {
          found.add((tokens[i].start, thing));
          taken.addAll(here);
        }
      }
    }
    for (var i = 0; i < tokens.length; i++) {
      if (taken.contains(i)) {
        continue;
      }
      final word = tokens[i][0]!;
      var thing = lexicon.whole[word];
      if (thing == null) {
        for (final (start, meant) in lexicon.starts) {
          if (word.startsWith(start)) {
            thing = meant;
            break;
          }
        }
      }
      if (thing != null) {
        found.add((tokens[i].start, thing));
        taken.add(i);
      }
    }
  }
  return found..sort((a, b) => a.$1.compareTo(b.$1));
}

List<(int, SongThing)> _japaneseIn(String line) {
  final found = <(int, SongThing)>[];
  final taken = {
    for (final m in _notJapanese.allMatches(line))
      for (var i = m.start; i < m.end; i++) i,
  };
  for (final (word, thing) in _japanese) {
    for (var at = line.indexOf(word);
        at >= 0;
        at = line.indexOf(word, at + word.length)) {
      final here = [for (var i = 0; i < word.length; i++) at + i];
      if (!here.any(taken.contains)) {
        found.add((at, thing));
        taken.addAll(here);
      }
    }
  }
  return found;
}
