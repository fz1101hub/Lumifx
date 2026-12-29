import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_map.dart';
import 'package:lumifx/src/core/song/song_title.dart';
import 'package:lumifx/src/core/song/song_words.dart';
import 'package:lumifx/src/core/song/timed_lyrics.dart';
import 'package:lumifx/src/core/song/words/japanese.dart';
import 'package:lumifx/src/core/text_fold.dart';

Duration s(num seconds) => Duration(microseconds: (seconds * 1e6).round());

List<SongThing> things(String line, String language) => [
      for (final (_, thing) in readLine(line, [language]).things) thing
    ];

void main() {
  group('the words', () {
    test('are known in the eight languages', () {
      expect(things('The rain falls on a burning fire', 'en'),
          [SongThing.rain, SongThing.fall, SongThing.fire, SongThing.fire]);
      expect(things("Sotto la pioggia, all'alba e il mare", 'it'),
          [SongThing.rain, SongThing.sunrise, SongThing.sea]);
      expect(things('Der Himmel ist blau, die Blätter grün', 'de'),
          [SongThing.sky, SongThing.blue, SongThing.green]);
      expect(things("L'étoile brûle dans la nuit", 'fr'),
          [SongThing.stars, SongThing.fire, SongThing.night]);
      expect(things('Mi corazón baila con la lluvia', 'es'),
          [SongThing.heart, SongThing.dance, SongThing.rain]);
      expect(things('De sterren en de regenboog', 'nl'),
          [SongThing.stars, SongThing.rainbow]);
      expect(things('O céu, o trovão e o coração', 'pt'),
          [SongThing.sky, SongThing.storm, SongThing.heart]);
      expect(things('夜空の星と花火', 'ja'), [
        SongThing.night,
        SongThing.sky,
        SongThing.stars,
        SongThing.fireworks,
      ]);
    });

    test('in two or three count once, as what they mean together', () {
      expect(things("I fuochi d'artificio!", 'it'), [SongThing.fireworks]);
      expect(things('Un arc-en-ciel', 'fr'), [SongThing.rainbow]);
      expect(things('D’or et de feu', 'fr'), [SongThing.gold, SongThing.fire]);
    });

    test('that mean something else are left alone', () {
      expect(things('Ich weiß nicht', 'de'), isEmpty);
      expect(things('Me llama', 'es'), isEmpty);
      expect(things('Tonight we ride', 'en'), isEmpty);
      expect(things('And then you rose', 'en'), isEmpty);
      expect(things('Fireplaces and starters', 'en'), isEmpty);
      expect(things('月曜日の空気', 'ja'), isEmpty);
      // A mare is no sea in English, nor is "or" gold.
      expect(things('The mare or the horse', 'en'), isEmpty);
    });

    test('are there for every thing in every language, each once', () {
      for (final MapEntry(key: code, value: language)
          in songLanguages.entries) {
        expect(language.things.keys.toSet(), SongThing.values.toSet(),
            reason: code);
        expect(language.feelings.keys.toSet(), SongFeeling.values.toSet(),
            reason: code);
        expect(listedTwice(code), isEmpty, reason: code);
        for (final words in [
          language.telling,
          ...language.things.values,
          ...language.feelings.values,
          language.other,
          language.not,
          language.notAfter,
          language.undo,
          language.undoNext,
          language.turn,
        ]) {
          for (final word in words.split(' ')) {
            // As the song's own words are read, or it is never found.
            expect(word, foldForSearch(word), reason: code);
            expect(word, matches(RegExp(r'^([\p{L}\d+]*\*?)$', unicode: true)),
                reason: code);
          }
        }
      }
      expect(japaneseThings.toSet(), SongThing.values.toSet());
      expect(japaneseTwice, isEmpty);
    });

    test('are light when they are sung, not when they are denied', () {
      for (final (language, line, expected)
          in <(String, String, List<SongThing>)>[
        ('it', 'Non piove più', []),
        ('it', 'Non c’è più il sole', []),
        ('it', 'Senza una stella', []),
        ('it', 'Non piove, ma c’è il sole', [SongThing.sun]),
        ('it', 'Non smettere di ballare', [SongThing.dance]),
        ('it', 'Non so dove brilla la luna', [SongThing.light, SongThing.moon]),
        ('en', "It isn't raining anymore", []),
        ('en', "Ain't no sunshine when she's gone", []),
        ('en', "Don't stop dancing", [SongThing.dance]),
        ('en', "Don't you wanna dance?", [SongThing.dance]),
        ('en', "Won't you kiss me", [SongThing.kiss]),
        ('en', "Don't you cry", []),
        ('en', 'Never mind, the fire burns', [SongThing.fire, SongThing.fire]),
        ('de', 'Es regnet nicht mehr', []),
        ('de', 'Kein Regen, nur Sonne', [SongThing.sun]),
        ('fr', 'Il ne pleut plus', []),
        ('fr', "J'ai pas de feu", []),
        ('fr', "C'est la pluie, pas le feu", [SongThing.rain]),
        ('es', 'Ya no hay luna', []),
        ('es', 'No para de llover', [SongThing.rain]),
        ('nl', 'Het regent niet', []),
        ('nl', 'Geen maan en geen zon', []),
        ('pt', 'Não chove mais', []),
        ('pt', 'Sem fogo, com estrelas', [SongThing.stars]),
        ('ja', '雨は降らない', []),
        ('ja', '笑えない', []),
        ('ja', '涙しか出ない', [SongThing.tears]),
        ('ja', '涙が止まらない', [SongThing.tears]),
        ('ja', '泣かないで', []),
      ]) {
        expect(things(line, language), expected, reason: line);
      }
    });

    test('in a way of saying mean the whole of it', () {
      expect(things('What the hell', 'en'), isEmpty);
      expect(things('Tutto il mondo in giro', 'it'), [SongThing.world]);
      expect(things('Tout le monde', 'fr'), isEmpty);
      expect(things('Vale la pena', 'es'), isEmpty);
      expect(readLine('Vale la pena', ['es']).feelings, isEmpty);
      expect(things('Spegni la luce', 'it'), [SongThing.night]);
      expect(things('I fall in love', 'en'), [SongThing.heart]);
      expect(things('Shooting star', 'en'), [SongThing.stars]);
      expect(things('今月の空港', 'ja'), isEmpty);
    });

    test('are looked for in the language of the song', () {
      expect(languagesOf('Che bello non pensare a questo mio cuore'), ['it']);
      expect(
          languagesOf('I will be there when you just have the time'), ['en']);
      expect(languagesOf('Yo quiero bailar porque es la noche, pero no hay'),
          ['es']);
      expect(languagesOf('Ich bin nicht der, mit dir und auch wir'), ['de']);
      expect(languagesOf('Je suis dans les bras pour toi et pas pour moi'),
          ['fr']);
      expect(
          languagesOf('Ik heb het niet voor jij en mij, maar ook dat'), ['nl']);
      expect(languagesOf('Você não foi com uma pra minha casa'), ['pt']);
      expect(languagesOf('ありがとうございます'), ['ja']);
      expect(
          languagesOf('Non so che questo mio mi fa, '
              'the way you and my love, that is just what you are'),
          containsAll(<String>['it', 'en']));
      expect(languagesOf('La la la'), ['en']);
    });
  });

  group('timed words', () {
    test('are read from the usual format', () {
      final lyrics = parseLrc('[ar: Someone]\n[00:12.50] First line\n'
          '[01:02.00][00:30.00]Again\n[00:15.00]\n'
          '[00:40.00] <00:40.00> Two <00:41.50> words\nno time\r\n');
      expect([
        for (final l in lyrics.lines) (l.at, l.text)
      ], [
        (s(12.5), 'First line'),
        (s(15), ''),
        (s(30), 'Again'),
        (s(40), ' Two  words'),
        (s(62), 'Again'),
      ]);
      expect(lyrics.lines[3].marks, [(0, s(40)), (5, s(41.5))]);
      expect(parseLrc('').isEmpty, isTrue);
      expect(parseLrc('[00:01.00]\n[00:09.00] ').isEmpty, isTrue);
    });

    test('and word by word from a Lyricsfile', () {
      final lyrics = parseLyricsfile("""
version: '1.0'
metadata:
  title: Something
  language: it
lines:
- text: Il ma-re blu
  start_ms: 1000
  end_ms: 4000
  words:
  - text: 'Il '
    start_ms: 1000
  - text: ma-
    start_ms: 1500
  - text: 're '
    start_ms: 2000
  - text: blu
    start_ms: 3200
- text: Senza parole
  start_ms: 5000
plain: |-
  Il mare blu
""");
      expect(lyrics.language, 'it');
      expect(lyrics.lines.first.marks,
          [(0, s(1)), (3, s(1.5)), (6, s(2)), (9, s(3.2))]);
      expect(lyrics.lines.first.end, s(4));
      expect(lyrics.lines.last.marks, isEmpty);
      expect(parseLyricsfile('- a: [').isEmpty, isTrue);
      expect(parseLyricsfile('just words').isEmpty, isTrue);
      // Lists of lists of lists, ten times as many at each step.
      final endless = StringBuffer('a0: &a0 ["xxxxxxxxxx"]\n');
      for (var i = 1; i < 12; i++) {
        endless
            .writeln('a$i: &a$i [${List.filled(10, '*a${i - 1}').join(',')}]');
      }
      endless.writeln('lines:\n  - {start_ms: 0, text: *a11}\n'
          '  - {start_ms: 9, text: 99}');
      expect(parseLyricsfile('$endless').lines.map((l) => l.text), ['', '99']);
      expect(parseLyricsfile('lines: 3').isEmpty, isTrue);
      expect(SongMap.of(lyrics).moments.single.at, s(3.2),
          reason: 'the blue when it is sung');
    });
  });

  group('the map', () {
    SongMap map(String lrc, {num? duration}) => SongMap.of(parseLrc(lrc),
        duration: duration == null ? null : s(duration));

    test('puts a word where it falls in its line', () {
      final moments =
          map('[00:10.00] the and you your fire\n[00:14.00] that is it')
              .moments;
      expect(moments.single.thing, SongThing.fire);
      // Its letters start at 17 of 21, at most in the four seconds.
      expect(moments.single.at, greaterThan(s(11)));
      expect(moments.single.at, lessThan(s(13.5)));
    });

    test('lets each light be seen, what says most first', () {
      final moments = map('''
[00:10.00] the love of you and the rainbow
[00:20.00] diamond
[00:22.00] diamond
[00:24.00] diamond
[00:29.00] diamond
''').moments;
      expect([
        for (final m in moments) m.thing
      ], [
        SongThing.rainbow,
        SongThing.diamond,
        SongThing.diamond,
      ]);
      expect(moments[1].at, s(20));
      expect(moments[2].at, s(29));
      for (final (i, m) in moments.indexed) {
        if (i > 0) {
          expect(moments[i - 1].end, lessThanOrEqualTo(m.at));
        }
      }
    });

    test('but colours may follow each other', () {
      final moments =
          map('[00:10.00] Red and yellow and pink and green, purple and blue\n'
                  '[00:16.00] the and you your')
              .moments;
      expect([
        for (final m in moments) m.thing
      ], [
        SongThing.red,
        SongThing.yellow,
        SongThing.pink,
        SongThing.green,
        SongThing.purple,
        SongThing.blue,
      ]);
    });

    test('tells the chorus and where no one sings', () {
      final parts = map('''
[00:12.00] one line of the verse
[00:16.00] another one of the verse
[00:20.00] here comes the chorus
[00:24.00] and everybody sings
[00:28.00] a second verse now
[00:32.00]
[00:50.00] here comes the chorus
[00:54.00] and everybody sings
''', duration: 90).parts;
      expect([
        for (final (_, part) in parts) part
      ], [
        SongPart.instrumental,
        SongPart.verse,
        SongPart.chorus,
        SongPart.verse,
        SongPart.instrumental,
        SongPart.chorus,
        SongPart.instrumental,
      ]);
      expect(parts.first.$1, Duration.zero);
      expect(parts[2].$1, s(20));
      final song = map('[00:01.00] a word sung at once', duration: 9);
      expect(song.parts, [(Duration.zero, SongPart.verse)]);
      expect(SongMap.empty.partAt(s(3)), SongPart.verse);
    });

    test('tells how each verse feels', () {
      final song = map('''
[00:02.00] You dance and smile and laugh with your friends
[00:06.00] the party is the best, happy and free
[00:20.00] and now I cry, my tears are all that is left
[00:24.00] so sad and lonely when it rains
[00:40.00] the war, the thunder and the power of the bombs
[00:44.00] let's go, they scream and fight
''', duration: 60);
      expect(song.feelings, [
        (Duration.zero, SongFeeling.joy),
        (s(20), SongFeeling.sorrow),
        (s(40), SongFeeling.energy),
      ]);
      expect(song.feelingAt(s(1)), SongFeeling.joy);
      expect(song.feelingAt(s(30)), SongFeeling.sorrow);
      expect(song.feelingAt(s(59)), SongFeeling.energy);
      expect(SongMap.empty.feelingAt(s(3)), isNull);
    });

    test('a chorus feels the same each time it comes', () {
      final song = map('''
[00:02.00] kiss me and hold me, my love and my heart
[00:06.00] the sweet lips that you have
[00:20.00] we were here and that is it
[00:24.00] when you have the time
[00:40.00] kiss me and hold me, my love and my heart
[00:44.00] the sweet lips that you have
''', duration: 60);
      expect(song.partAt(s(3)), SongPart.chorus);
      expect(song.feelingAt(s(3)), SongFeeling.love);
      expect(song.feelingAt(s(41)), SongFeeling.love);
    });

    test('and says nothing where the words do not', () {
      final song = map('''
[00:02.00] this is what they said to me
[00:06.00] and that was just the way it was
''', duration: 60);
      expect(song.feelings, [(Duration.zero, null)]);
    });

    test('what is denied feels the other way', () {
      Map<SongFeeling, double> feels(String line, String language) =>
          readLine(line, [language]).feelings;
      expect(feels('Non sono felice', 'it').keys, [SongFeeling.sorrow]);
      expect(feels('No more tears, no pain', 'en'), isEmpty);
      expect(feels('Vivere senza te', 'it').keys, [SongFeeling.sorrow]);
      expect(feels('Non so stare senza te', 'it').keys, [SongFeeling.sorrow]);
      expect(feels('Ohne dich', 'de').keys, [SongFeeling.sorrow]);
      expect(feels('Forte, più forte!', 'it')[SongFeeling.energy], 2);
    });

    test('nothing sung is nothing to follow', () {
      expect(map('').moments, isEmpty);
      expect(map('[00:01.00] ').parts, isEmpty);
    });
  });

  group('the title', () {
    (String, String) tidy(String title, String artist) {
      final song = tidySong(Song(title: title, artist: artist));
      return (song.title, song.artist);
    }

    test('is taken from what video sites and records add', () {
      expect(
          tidy('Queen - Bohemian Rhapsody (Official Video Remastered)',
              'Queen Official'),
          ('Bohemian Rhapsody', 'Queen'));
      expect(tidy('Here Comes The Sun - Remastered 2009', 'The Beatles'),
          ('Here Comes The Sun', 'The Beatles'));
      expect(tidy('Shallow [feat. Someone]', 'Lady Gaga - Topic'),
          ('Shallow', 'Lady Gaga'));
      expect(tidy('Adele - Skyfall', 'AdeleVEVO'), ('Skyfall', 'Adele'));
      expect(tidy('Skyfall', 'Adele'), ('Skyfall', 'Adele'));
    });

    test('but what makes it another song stays', () {
      expect(tidy('Albachiara (Live 1990)', 'Vasco Rossi').$1,
          'Albachiara (Live 1990)');
      expect(
          tidy('Stay (I Missed You)', 'Lisa Loeb').$1, 'Stay (I Missed You)');
      expect(tidy('Wake Me Up - Acoustic Version', 'Avicii').$1,
          'Wake Me Up - Acoustic Version');
    });

    test('two spellings are one name', () {
      expect(sameName('Mahmood, Blanco', 'Mahmood & BLANCO'), isTrue);
      expect(sameName('Måneskin', 'Maneskin'), isTrue);
      expect(sameName('Nel blu, dipinto di blu', 'Nel Blu Dipinto di Blu'),
          isTrue);
      expect(sameName('Queen', 'Adele'), isFalse);
      expect(sameName('', ''), isFalse);
    });
  });
}
