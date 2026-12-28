import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/song/song.dart';
import 'package:lumifx/src/core/song/song_map.dart';
import 'package:lumifx/src/core/song/song_title.dart';
import 'package:lumifx/src/core/song/song_words.dart';
import 'package:lumifx/src/core/song/timed_lyrics.dart';

Duration s(num seconds) => Duration(microseconds: (seconds * 1e6).round());

List<SongThing> things(String line, String language) => [
      for (final (_, thing) in thingsIn(line, [language])) thing
    ];

void main() {
  group('the words', () {
    test('are known in the eight languages', () {
      expect(things('The rain falls on a burning fire', 'en'),
          [SongThing.rain, SongThing.fire, SongThing.fire]);
      expect(things("Sotto la pioggia, all'alba e il mare", 'it'),
          [SongThing.rain, SongThing.sun, SongThing.sea]);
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
