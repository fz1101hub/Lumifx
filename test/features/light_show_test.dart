import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/core/effects/effect.dart';
import 'package:lumifx/src/core/effects/effect_event.dart';
import 'package:lumifx/src/core/effects/engine/effect_renderer.dart';
import 'package:lumifx/src/core/effects/engine/flash_guard.dart';
import 'package:lumifx/src/core/sound/score.dart';
import 'package:lumifx/src/core/sound/show_music.dart';
import 'package:lumifx/src/core/sound/soundscape.dart';
import 'package:lumifx/src/features/shows/concert.dart';
import 'package:lumifx/src/features/shows/light_show.dart';
import 'package:lumifx/src/features/shows/show_catalog.dart';

import '../support/flash_count.dart';

const _look = Look(['#000040'], ['#FF0000', '#00FF00']);

LightShow _show(List<Passage> passages, List<Look> looks) => LightShow(
      score: Score(id: 'test', meter: 4, passages: passages),
      looks: looks,
      name: 'Test',
      description: 'Test',
      collection: 'Party',
    );

/// The moments (in milliseconds from the start) a `notes` event lights up.
List<int> _times(EffectEvent event) => [
      for (final at in event.parameters['at']! as List)
        event.at.inMilliseconds + (at as num).round(),
    ];

void main() {
  test('every piece has its show, and every show plays its piece', () {
    expect(builtinShows, hasLength(showScores.length));
    for (final score in showScores) {
      final show = builtinShows.singleWhere((s) => s.id == 'show_${score.id}');
      expect(soundscapeOf(show).melody, same(score));
      expect(followsTune(show), isTrue);
      expect(show.kind, EffectKind.show);
      expect(show.isLooping, isFalse);
      expect(show.cycleLength, greaterThan(score.length),
          reason: 'the last note rings out');
      expect(show.hasRapidFlashes, isFalse);
      expect(show.usesMicrophone || show.usesCamera, isFalse);
    }
  });

  test('the lights change exactly when notes sound', () {
    for (final show in builtinShows.cast<LightShow>()) {
      final score = show.score;
      final sounding = {
        for (var i = 0; i < score.passages.length; i++)
          for (final beat in score.onsets(i))
            score.timeOf(i, beat).inMilliseconds,
      };
      var moments = 0;
      for (final event in show.events) {
        final points = event.parameters['points'];
        for (final at in [
          if (event.type == EffectEventTypes.notes) ..._times(event),
          // A spot follows the run of notes: there on each of them. (Not
          // the slow waves, a bar each way.)
          if (points is List && points.length > 12)
            for (var i = 0; i < points.length; i += 2)
              event.at.inMilliseconds + (points[i] as num).round(),
        ]) {
          expect(
            [for (var d = -2; d <= 2; d++) at + d].any(sounding.contains),
            isTrue,
            reason: '${show.id} at $at ms',
          );
          moments++;
        }
      }
      expect(moments, greaterThan(20), reason: show.id);
    }
  });

  test('the light moves with the tune, from its lowest note to its highest',
      () {
    final show = _show(
      const [
        Passage(bars: 1, bpm: 60, tune: Line(Voice.flute, 'c4 e4 g4 c5 |')),
      ],
      const [_look],
    );
    final notes = show.events
        .firstWhere((e) => e.type == EffectEventTypes.notes)
        .parameters;
    expect(notes['at'], [0, 1000, 2000, 3000]);
    final positions = (notes['positions']! as List).cast<num>();
    expect(positions.first, 0);
    expect(positions.last, 1);
    expect(positions, orderedEquals([...positions]..sort()));
  });

  test('in fast music the strong beats win', () {
    final show = _show(
      const [
        Passage(
          bars: 2,
          bpm: 160,
          tune: Line(Voice.strings,
              'c4:.25 d4 e4 f4 g4 f4 e4 d4 c4 d4 e4 f4 g4 f4 e4 d4 |'),
        ),
      ],
      const [
        Look(['#000040'], ['#FF0000'], moves: [Move.pulse]),
      ],
    );
    final times =
        _times(show.events.firstWhere((e) => e.type == EffectEventTypes.notes));
    // At 160 a beat lasts 375 ms: the first and the third of each bar.
    expect(times.first, 0);
    expect(times, contains(750));
    expect(times, contains(1500));
    for (var i = 1; i < times.length; i++) {
      expect(times[i] - times[i - 1], greaterThanOrEqualTo(419));
    }
  });

  test('a crash of cymbals lights the whole room', () {
    final show = _show(
      const [
        Passage(
          bars: 1,
          bpm: 60,
          tune: Line(Voice.brass, 'c4 e4 g4 c5 |'),
          drums: [Beat(Drum.cymbal, '..X.')],
        ),
      ],
      const [_look],
    );
    final crash =
        show.events.where((e) => e.type == EffectEventTypes.magicFlash).first;
    expect(crash.at, const Duration(seconds: 2));
    expect(crash.parameters['target'], 'all');
    final frames = EffectRenderer(show, slotCount: 3).render(const Duration(
      milliseconds: 2150,
    ));
    expect(frames.every((f) => f.brightness > 0.6), isTrue);
  });

  test('never more than three flashes a second, the guard hardly at work', () {
    const step = Duration(milliseconds: 20);
    for (final show in builtinShows) {
      for (final lamps in [1, 2, 3, 5, 8]) {
        final renderer = EffectRenderer(show, slotCount: lamps);
        final guard = FlashGuard();
        final made = [
          for (var at = Duration.zero; at < show.cycleLength; at += step)
            renderer.render(at),
        ];
        final shown = [for (final frames in made) guard.apply(frames, step)];
        final reason = '${show.id} on $lamps';
        expect(flashesPerSecond(shown, step), lessThanOrEqualTo(3),
            reason: reason);
        // The notes are spaced for it already: what is held back is little.
        expect(flashesPerSecond(made, step), lessThanOrEqualTo(4),
            reason: reason);
        final held = [
          for (final (i, frames) in made.indexed)
            for (final (lamp, frame) in frames.indexed)
              if (shown[i][lamp] != frame) i,
        ].length;
        expect(held / (made.length * lamps), lessThan(0.05), reason: reason);
      }
    }
  });

  test('the concert: everyday pieces, with the Christmas ones in season', () {
    final june = concertShows(DateTime(2026, 6, 15));
    final december = concertShows(DateTime(2026, 12, 20));
    expect(june.map((s) => s.collection), isNot(contains('Christmas Shows')));
    expect(
        december.where((s) => s.collection == 'Christmas Shows'), hasLength(3));
    for (final concert in [june, december]) {
      expect(concert.toSet(), hasLength(concert.length));
      expect(concert.last.id, 'show_ode_to_joy');
      expect(concert.map((s) => s.id), isNot(contains('show_happy_birthday')));
    }
  });
}
