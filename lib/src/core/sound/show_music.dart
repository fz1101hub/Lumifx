import 'score.dart';

/// The music of the light shows. Every piece is out of copyright (its
/// composer died more than seventy years ago) or our own, and arranged
/// here for the app's own voices: no recording, nothing to license.

// --- In the Hall of the Mountain King (Edvard Grieg, 1875) ----------------

const _king = 'b2:.5 c#3 d3 e3 f#3 d3 f#3:1 | f3:.5 c#3 f3:1 e3:.5 c3 e3:1 | '
    'b2:.5 c#3 d3 e3 f#3 d3 f#3 b3 | a3 f#3 d3 f#3 a3:2 |';
const _kingLast =
    'b2:.5 c#3 d3 e3 f#3 d3 f#3:1 | f3:.5 c#3 f3:1 e3:.5 c3 e3:1 | '
    'b2:.5 c#3 d3 e3 f#3 d3 f#3 b3 | f#3 d3 f#3 b3 b2:2 |';
const _kingUp = 'f#3:.5 g#3 a#3 b3 c#4 a#3 c#4:1 | '
    'd4:.5 a#3 d4:1 c#4:.5 a#3 c#4:1 | '
    'f#3:.5 g#3 a#3 b3 c#4 a#3 c#4:1 | d4:.5 a#3 d4:1 c#4:2 |';
const _kingBass = 'b1:1 f#2 b1 f#2 | b1 f#2 b1 f#2 | b1 f#2 b1 f#2 | '
    'd2 a2 d2 a2 |';
const _kingUpBass = 'f#2:1 c#3 f#2 c#3 |';
const _kingChords = 'r:.5 b3+d4 r b3+d4 r b3+d4 r b3+d4 | '
    'r c#4+f4 r c#4+f4 r c4+e4 r c4+e4 | '
    'r b3+d4 r b3+d4 r b3+d4 r b3+d4 | r d4+f#4 r d4+f#4 r d4+f#4 r d4+f#4 |';
const _kingUpChords = 'r:.5 a#3+c#4 r a#3+c#4 r a#3+c#4 r a#3+c#4 | '
    'r a#3+d4 r a#3+d4 r a#3+c#4 r a#3+c#4 |';

/// On tiptoe at first, then faster and louder until the whole mountain
/// is after you.
final mountainKing = Score(
  id: 'mountain_king',
  meter: 4,
  room: 0.35,
  passages: const [
    Passage(
      bars: 1,
      bpm: 80,
      loud: 0.35,
      tune: Line(Voice.brass, 'f#2+f#3:3.5 r:.5 |'),
    ),
    Passage(
      bars: 4,
      bpm: 116,
      bpmTo: 120,
      loud: 0.35,
      tune: Line(Voice.pizzicato, _king),
      others: [
        Line(Voice.reed, _king, volume: 0.5, short: true),
        Line(Voice.bass, _kingBass, volume: 0.7),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 120,
      bpmTo: 127,
      loud: 0.42,
      tune: Line(Voice.pizzicato, _king, shift: 12),
      others: [
        Line(Voice.reed, _king, shift: 12, volume: 0.45, short: true),
        Line(Voice.bass, _kingBass, volume: 0.8),
        Line(Voice.pizzicato, _kingChords, volume: 0.35),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 127,
      bpmTo: 134,
      loud: 0.5,
      tune: Line(Voice.strings, _kingUp, shift: 12, short: true),
      others: [
        Line(Voice.pizzicato, _kingUp, shift: 12, volume: 0.7),
        Line(Voice.bass, _kingUpBass, volume: 0.8),
        Line(Voice.pizzicato, _kingUpChords, volume: 0.4),
      ],
      drums: [Beat(Drum.tambourine, '.x.x.x.x', volume: 0.35)],
    ),
    Passage(
      bars: 4,
      bpm: 134,
      bpmTo: 144,
      loud: 0.6,
      tune: Line(Voice.strings, _kingUp, shift: 24, short: true),
      others: [
        Line(Voice.flute, _kingUp, shift: 24, volume: 0.6, short: true),
        Line(Voice.bass, _kingUpBass),
        Line(Voice.strings, _kingUpChords, volume: 0.5, short: true),
      ],
      drums: [Beat(Drum.tambourine, '.x.x.x.X', volume: 0.5)],
    ),
    Passage(
      bars: 4,
      bpm: 144,
      bpmTo: 162,
      loud: 0.72,
      loudTo: 0.82,
      tune: Line(Voice.strings, _king, shift: 24, short: true),
      others: [
        Line(Voice.brass, _king, shift: 12, volume: 0.5, short: true),
        Line(Voice.bass, _kingBass),
        Line(Voice.timpani, 'b2:2 b2 |', volume: 0.5),
        Line(Voice.strings, _kingChords, volume: 0.55, short: true),
      ],
      drums: [
        Beat(Drum.snare, '.x.x.x.x', volume: 0.6),
        Beat(Drum.tambourine, 'x.x.x.x.', volume: 0.5),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 162,
      bpmTo: 184,
      loud: 0.88,
      loudTo: 0.95,
      tune: Line(Voice.strings, _king, shift: 24, short: true),
      others: [
        Line(Voice.flute, _king, shift: 36, volume: 0.5, short: true),
        Line(Voice.brass, _king, shift: 12, volume: 0.8, short: true),
        Line(Voice.bass, _kingBass),
        Line(Voice.timpani, 'b2:1 f#2 b2 f#2 |', volume: 0.6),
        Line(Voice.brass, _kingChords, volume: 0.5, short: true),
      ],
      drums: [
        Beat(Drum.cymbal, 'X.......', bars: 2, volume: 0.8),
        Beat(Drum.kick, 'x.x.x.x.', volume: 0.7),
        Beat(Drum.snare, '.x.x.x.x', volume: 0.9),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 184,
      bpmTo: 208,
      loud: 1,
      tune: Line(Voice.strings, _kingLast, shift: 24, short: true),
      others: [
        Line(Voice.flute, _kingLast, shift: 36, volume: 0.6, short: true),
        Line(Voice.brass, _kingLast, shift: 12, short: true),
        Line(Voice.bass, _kingBass),
        Line(Voice.timpani, 'b2:1 f#2 b2 f#2 |', volume: 0.7),
        Line(Voice.brass, _kingChords, volume: 0.6, short: true),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...', volume: 0.9),
        Beat(Drum.kick, 'x.x.x.x.'),
        Beat(Drum.snare, '.X.X.X.X'),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 184,
      loud: 1,
      tune: Line(
        Voice.strings,
        'b4+d5+f#5+b5:.5 r:1.5 b4+d5+f#5+b5:.5 r:1.5 | '
        'b3:.25 c#4 d4 e4 f#4 g4 a4 a#4 b4:.5 r:1.5 | '
        'b4+d5+f#5+b5:.5 r:1.5 f#4+a#4+c#5+f#5:.5 r:1.5 | '
        'b4+d5+f#5+b5:3 r:1 |',
      ),
      others: [
        Line(
          Voice.brass,
          'b2+b3+f#4:.5 r:1.5 b2+b3+f#4:.5 r:1.5 | '
          'b2:.25 c#3 d3 e3 f#3 g3 a3 a#3 b3:.5 r:1.5 | '
          'b2+b3+f#4:.5 r:1.5 f#2+a#3+f#4:.5 r:1.5 | b2+b3+d4+f#4:3 r:1 |',
        ),
        Line(Voice.timpani, 'b2:2 b2 | r:2 b2 | b2 f#2 | b2:4 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X.X...X.X.X.X...', bars: 4),
        Beat(Drum.kick, 'X.X...X.X.X.X...', bars: 4),
      ],
    ),
  ],
);

// --- Can-can: the galop from Orpheus in the Underworld (Offenbach, 1858) --

const _canCan = 'g4:2 | a4:.5 c5 b4 a4 | d5:1 d5 | d5:.5 e5 b4 c5 | '
    'a4:1 a4 | a4:.5 c5 b4 a4 | g4 g5 f#5 e5 | d5 c5 b4 a4 | '
    'g4:2 | a4:.5 c5 b4 a4 | d5:1 d5 | d5:.5 e5 b4 c5 | '
    'a4:1 a4 | a4:.5 c5 b4 a4 | g4 d5 a4 b4 | g4:1 d4 |';
const _canCanBass = 'g2:1 d2 | d2 a2 | g2 d2 | g2 d2 | d2 a2 | d2 a2 | '
    'g2 d2 | d2 a2 | g2 d2 | d2 a2 | g2 d2 | g2 d2 | d2 a2 | d2 a2 | '
    'd2 d2 | g2 g2 |';
const _canCanChords = 'r:.5 b3+d4 r b3+d4 | r c4+f#4 r c4+f#4 | '
    'r b3+d4 r b3+d4 | r b3+d4 r b3+d4 | r c4+f#4 r c4+f#4 | '
    'r c4+f#4 r c4+f#4 | r b3+d4 r b3+d4 | r c4+f#4 r c4+f#4 | '
    'r b3+d4 r b3+d4 | r c4+f#4 r c4+f#4 | r b3+d4 r b3+d4 | '
    'r b3+d4 r b3+d4 | r c4+f#4 r c4+f#4 | r c4+f#4 r c4+f#4 | '
    'r b3+d4 r c4+f#4 | r b3+d4 r b3+d4 |';
const _canCanHigh = 'f#6:1 d6 | b5 a5 | a5:.5 e5 f#5 g5 | f#5 e5 d5:1 | '
    'f#6 d6 | b5 a5 | g#5:.5 a5 b5 c#6 | e6 d6 d6:1 | '
    'f#6 d6 | b5 a5 | a5:.5 e5 f#5 g5 | f#5 e5 d5:1 | '
    'f#6 d6 | b5 a5 | g#5:.5 a5 b5 c#6 | d6:1 d6 |';

/// Everybody kicking in a row.
final canCan = Score(
  id: 'can_can',
  meter: 2,
  passages: const [
    Passage(
      bars: 4,
      bpm: 150,
      loud: 0.8,
      tune: Line(
        Voice.brass,
        'd5:.75 d4:.25 d4:.75 d4:.25 | d4:.75 d4:.25 d4:.75 d4:.25 | '
        'd4:.75 d4:.25 d4:.75 d4:.25 | d4:.75 d4:.25 d4:1 |',
        shift: 12,
      ),
      others: [
        Line(Voice.bass, 'd2:1 d2 |'),
        Line(Voice.strings, 'c4+f#4+a4:.5 r:1.5 | r:2 | r:2 | r:2 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...', bars: 4),
        Beat(Drum.snare, 'x..xx..x', volume: 0.7),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 152,
      loud: 0.62,
      tune: Line(Voice.flute, _canCan, shift: 12),
      others: [
        Line(Voice.pizzicato, _canCan, volume: 0.6),
        Line(Voice.bass, _canCanBass),
        Line(Voice.strings, _canCanChords, volume: 0.5, short: true),
      ],
      drums: [
        Beat(Drum.tambourine, '.x.x', volume: 0.5),
        Beat(Drum.kick, 'x.x.', volume: 0.5),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 154,
      loud: 0.78,
      tune: Line(Voice.strings, _canCanHigh),
      others: [
        Line(Voice.flute, _canCanHigh, volume: 0.5),
        Line(
            Voice.bass,
            'd2:1 a2 | g2 d2 | a2 e2 | d2 a2 | '
            'd2 a2 | g2 d2 | e2 a2 | d2 a2 |'),
        Line(
          Voice.strings,
          'r:.5 a3+f#4 r a3+f#4 | r b3+d4 r a3+d4 | r g3+c#4 r g3+c#4 | '
          'r a3+f#4 r a3+f#4 | r a3+f#4 r a3+f#4 | r b3+d4 r a3+d4 | '
          'r g#3+d4 r g3+c#4 | r a3+f#4 r a3+f#4 |',
          volume: 0.55,
          short: true,
        ),
      ],
      drums: [
        Beat(Drum.kick, 'x.x.', volume: 0.6),
        Beat(Drum.snare, '.x.x', volume: 0.5),
        Beat(Drum.cymbal, 'x.......', bars: 4, volume: 0.6),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 158,
      bpmTo: 172,
      loud: 0.92,
      loudTo: 1,
      tune: Line(Voice.strings, _canCan, shift: 12),
      others: [
        Line(Voice.brass, _canCan, volume: 0.9),
        Line(Voice.celesta, _canCan, shift: 24, volume: 0.4),
        Line(Voice.bass, _canCanBass),
        Line(Voice.brass, _canCanChords, volume: 0.45, short: true),
      ],
      drums: [
        Beat(Drum.kick, 'X.X.'),
        Beat(Drum.snare, '.x.x', volume: 0.8),
        Beat(Drum.tambourine, 'xxxx', volume: 0.5),
        Beat(Drum.cymbal, 'X...', bars: 4, volume: 0.9),
      ],
    ),
    Passage(
      bars: 6,
      bpm: 172,
      loud: 1,
      tune: Line(
        Voice.strings,
        'g5:.5 d5 g5 d5 | g5 d5 g5 d5 | g5 g5:.25 g5 g5:.5 g5 | '
        'g5 g5:.25 g5 g5:.5 g5 | b4+d5+g5:.5 r b4+d5+g5 r | b4+d5+g5+g6:2 |',
      ),
      others: [
        Line(
          Voice.brass,
          'g4:.5 d4 g4 d4 | g4 d4 g4 d4 | g4 g4:.25 g4 g4:.5 g4 | '
          'g4 g4:.25 g4 g4:.5 g4 | g3+b3+d4:.5 r g3+b3+d4 r | g3+b3+d4+g4:2 |',
        ),
        Line(Voice.bass, 'g2:1 d2 | g2 d2 | g2 g2 | g2 g2 | g2 g2 | g2:2 |'),
      ],
      drums: [
        Beat(Drum.kick, 'x.x.x.x.x.x.x.x.x.x.x...', bars: 6),
        Beat(Drum.snare, '.x.x.x.xx.xxx.xx........', bars: 6),
        Beat(Drum.cymbal, 'X.......x.......X.X.X...', bars: 6),
      ],
    ),
  ],
);

// --- William Tell: the gallop of the overture (Rossini, 1829) -------------

const _tell = 'b4:.5 b4:.25 b4 b4:.5 b4:.25 b4 | e5:.5 f#5 g#5 b4:.25 b4 | '
    'b4:.5 b4:.25 b4 e5:.5 g#5:.25 g#5 | f#5:.5 d#5 b4 b4:.25 b4 | '
    'b4:.5 b4:.25 b4 b4:.5 b4:.25 b4 | e5:.5 f#5 g#5 e5:.25 g#5 | '
    'b5:1.25 a5:.25 g#5 f#5 |';
const _tellDark =
    'g#5:.5 g#5:.25 g#5 g#5:.5 g#5:.25 g#5 | g#5:.5 c#6 g#5 c#6 | '
    'g#5 c#6 g#5 f#5 | e5 d#5 c#5 g#5:.25 g#5 | '
    'g#5:.5 g#5:.25 g#5 g#5:.5 g#5:.25 g#5 | g#5:.5 c#6 g#5 c#6 | '
    'g#5 c#6 b5 a#5 |';
const _tellBridge = 'f#5:.5 f#5:.25 f#5 f#5:.5 g#5 | a5 f#5:1 a5:.5 | '
    'g#5 e5:1 g#5:.5 | f#5 f#5 f#5 f#5:.25 f#5 | '
    'f#5:.5 f#5:.25 f#5 f#5:.5 g#5 | a5 f#5:1 a5:.5 | '
    'g#5 e5:1 g#5:.5 | f#5:1.5 b4:.25 b4 |';
const _tellBass =
    'e2:1 b2 | e2 b2 | e2 b2 | b1 f#2 | e2 b2 | e2 b2 | b1 b1 | e2 b2 |';
const _tellChords = 'r:.5 g#3+b3+e4 r g#3+b3+e4 | r g#3+b3+e4 r g#3+b3+e4 | '
    'r g#3+b3+e4 r g#3+b3+e4 | r a3+b3+d#4 r a3+b3+d#4 | '
    'r g#3+b3+e4 r g#3+b3+e4 | r g#3+b3+e4 r g#3+b3+e4 | '
    'r g#3+b3+e4 r a3+b3+d#4 | r g#3+b3+e4 r g#3+b3+e4 |';
const _tellDarkBass =
    'c#2:1 g#2 | c#2 g#2 | c#2 g#2 | g#2 c#2 | c#2 g#2 | c#2 g#2 | '
    'f#2 f#2 | b1 b1 |';
const _tellDarkChords = 'r:.5 e4+g#4 r e4+g#4 | r e4+g#4 r e4+g#4 | '
    'r e4+g#4 r e4+g#4 | r d#4+f#4 r e4+g#4 | r e4+g#4 r e4+g#4 | '
    'r e4+g#4 r e4+g#4 | r e4+a#4 r e4+a#4 | r d#4+f#4 r d#4+f#4 |';

/// Horses at full tilt.
final williamTell = Score(
  id: 'william_tell',
  meter: 2,
  passages: const [
    Passage(
      bars: 8,
      bpm: 146,
      loud: 0.7,
      tune: Line(
        Voice.brass,
        'b4:1.5 b4:.25 b4 | b4:1.5 b4:.25 b4 | b4:.5 g#4 e4 g#4 | '
        'b4 g#4 b4 e5 | b4 g#4 e4 g#4 | b4 g#4 b4 e5 | '
        'b4 b4:.25 b4 b4:.5 b4 | b4:1.5 b4:.25 b4 |',
      ),
      others: [
        Line(
          Voice.brass,
          'e4:1.5 e4:.25 e4 | e4:1.5 e4:.25 e4 | g#4:.5 e4 b3 e4 | '
          'g#4 e4 g#4 g#4 | g#4 e4 b3 e4 | g#4 e4 g#4 g#4 | '
          'e4 e4:.25 e4 e4:.5 e4 | e4:1.5 r:.5 |',
          volume: 0.7,
        ),
      ],
      drums: [Beat(Drum.snare, '................x.xxx.xxx.......', bars: 4)],
    ),
    Passage(
      bars: 8,
      bpm: 152,
      loud: 0.6,
      tune: Line(Voice.strings, '$_tell e5:.5 g#5 e5 b5:.25 b5 |', short: true),
      others: [
        Line(Voice.pizzicato, '$_tell e5:.5 g#5 e5 r |', volume: 0.6),
        Line(Voice.bass, _tellBass),
        Line(Voice.strings, _tellChords, volume: 0.5, short: true),
      ],
      drums: [Beat(Drum.snare, 'x.xxx.xx', volume: 0.35)],
    ),
    Passage(
      bars: 8,
      bpm: 152,
      loud: 0.75,
      tune: Line(Voice.strings, '$_tell e5:.5 g#5 e5 g#4:.25 g#4 |',
          shift: 12, short: true),
      others: [
        Line(Voice.flute, '$_tell e5:.5 g#5 e5 r |',
            shift: 12, volume: 0.6, short: true),
        Line(Voice.brass, '$_tell e5:.5 g#5 e5 r |', volume: 0.4, short: true),
        Line(Voice.bass, _tellBass),
        Line(Voice.strings, _tellChords, volume: 0.55, short: true),
      ],
      drums: [
        Beat(Drum.snare, 'x.xxx.xx', volume: 0.5),
        Beat(Drum.kick, 'x.x.', volume: 0.6),
        Beat(Drum.cymbal, 'x...', bars: 4, volume: 0.6),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 152,
      loud: 0.62,
      tune: Line(Voice.strings, '$_tellDark b5 a#5 b5 g#5:.25 g#5 |',
          short: true),
      others: [
        Line(Voice.bass, _tellDarkBass),
        Line(Voice.strings, _tellDarkChords, volume: 0.55, short: true),
      ],
      drums: [Beat(Drum.snare, 'x.xxx.xx', volume: 0.35)],
    ),
    Passage(
      bars: 8,
      bpm: 152,
      loud: 0.72,
      tune: Line(Voice.strings, '$_tellDark b5:1.5 f#5:.25 f#5 |', short: true),
      others: [
        Line(Voice.reed, '$_tellDark b5:1.5 r:.5 |',
            shift: -12, volume: 0.6, short: true),
        Line(Voice.bass, _tellDarkBass),
        Line(Voice.strings, _tellDarkChords, volume: 0.6, short: true),
      ],
      drums: [
        Beat(Drum.snare, 'x.xxx.xx', volume: 0.45),
        Beat(Drum.kick, 'x.x.', volume: 0.5),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 152,
      loud: 0.68,
      loudTo: 0.85,
      tune: Line(Voice.brass, _tellBridge, short: true),
      others: [
        Line(Voice.flute, _tellBridge, volume: 0.7, short: true),
        Line(
            Voice.bass,
            'b1:1 f#2 | b1 f#2 | e2 b2 | b1 f#2 | '
            'b1 f#2 | b1 f#2 | e2 b2 | b1 b1 |'),
        Line(
          Voice.strings,
          'r:.5 a3+d#4 r a3+d#4 | r a3+d#4 r a3+d#4 | r g#3+e4 r g#3+e4 | '
          'r a3+d#4 r a3+d#4 |',
          volume: 0.6,
          short: true,
        ),
      ],
      drums: [
        Beat(Drum.snare, 'x.xxx.xx', volume: 0.5),
        Beat(Drum.tambourine, '.x.x', volume: 0.5),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 154,
      loud: 0.88,
      tune: Line(Voice.strings, '$_tell e5:.5 g#5 e5 b5:.25 b5 |', short: true),
      others: [
        Line(Voice.brass, '$_tell e5:.5 g#5 e5 r |', volume: 0.8, short: true),
        Line(Voice.bass, _tellBass),
        Line(Voice.strings, _tellChords, volume: 0.6, short: true),
      ],
      drums: [
        Beat(Drum.snare, 'x.xxx.xx', volume: 0.7),
        Beat(Drum.kick, 'x.x.', volume: 0.8),
        Beat(Drum.cymbal, 'X...', bars: 4, volume: 0.8),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 156,
      bpmTo: 164,
      loud: 1,
      tune: Line(Voice.strings, '$_tell e5:.5 g#5 e5 e4:.25 e4 |',
          shift: 12, short: true),
      others: [
        Line(Voice.flute, '$_tell e5:.5 g#5 e5 r |',
            shift: 12, volume: 0.6, short: true),
        Line(Voice.brass, '$_tell e5:.5 g#5 e5 r |', short: true),
        Line(Voice.bass, _tellBass),
        Line(Voice.brass, _tellChords, volume: 0.5, short: true),
        Line(Voice.timpani, 'e2:1 b2 |', volume: 0.5),
      ],
      drums: [
        Beat(Drum.snare, 'X.xxX.xx', volume: 0.8),
        Beat(Drum.kick, 'X.X.'),
        Beat(Drum.cymbal, 'X...', bars: 2, volume: 0.8),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 166,
      loud: 1,
      tune: Line(
        Voice.strings,
        'e5:.5 e5:.25 e5 e5:.5 e5:.25 e5 | e5:.5 g#5 b5 e6 | '
        'e5 e5:.25 e5 e5:.5 e5:.25 e5 | e5:.5 g#5 b5 e6 | '
        'e6 b5 e6 b5 | e6 b5 e6 b5 | '
        'e5+g#5+b5+e6 r e5+g#5+b5+e6 r | e5+g#5+b5+e6:2 |',
      ),
      others: [
        Line(
          Voice.brass,
          'e4:.5 e4:.25 e4 e4:.5 e4:.25 e4 | e4:.5 g#4 b4 e5 | '
          'e4 e4:.25 e4 e4:.5 e4:.25 e4 | e4:.5 g#4 b4 e5 | '
          'e5 b4 e5 b4 | e5 b4 e5 b4 | '
          'e4+g#4+b4 r e4+g#4+b4 r | e4+g#4+b4+e5:2 |',
        ),
        Line(
            Voice.bass,
            'e2:1 b1 | e2 b1 | e2 b1 | e2 b1 | '
            'e2 b1 | e2 b1 | e2 e2 | e2:2 |'),
        Line(
            Voice.timpani,
            'e2:1 b2 | e2 b2 | e2 b2 | e2 b2 | '
            'e2:.5 e2 e2 e2 | e2 e2 e2 e2 | e2:1 e2 | e2:2 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...X...X.X.X.X.', bars: 8, volume: 0.9),
        Beat(
            Drum.snare,
            'x.xxx.xx'
            'x.x.x.x.'
            'x.xxx.xx'
            'x.x.x.x.'
            'x.x.x.x.'
            'x.x.x.x.'
            '........'
            '........',
            bars: 8),
      ],
    ),
  ],
);

// --- Spring, from The Four Seasons (Antonio Vivaldi, 1725) ----------------

const _springA = 'g#5:.5 g#5 g#5 f#5:.25 e5 b5:1.5 b5:.25 a5 | '
    'g#5:.5 g#5 g#5 f#5:.25 e5 b5:1.5 b5:.25 a5 |';
const _springALow = 'e5:.5 e5 e5 d#5:.25 c#5 g#5:1.5 g#5:.25 f#5 | '
    'e5:.5 e5 e5 d#5:.25 c#5 g#5:1.5 g#5:.25 f#5 |';
const _springB = 'b5:.5 a5:.25 g#5 a5:.5 b5 c#6 b5:1 e5:.5 | '
    'b5 a5:.25 g#5 a5:.5 b5 c#6 b5:1 e5:.5 | '
    'c#6 b5:1 a5:.5 g#5 f#5:.25 e5 '
    'f#5:.125 g#5 f#5 g#5 f#5 g#5 f#5 g#5 |';
const _springBLow = 'g#5:.5 f#5:.25 e5 f#5:.5 g#5 a5 g#5:1 e5:.5 | '
    'g#5 f#5:.25 e5 f#5:.5 g#5 a5 g#5:1 e5:.5 | '
    'a5 g#5:1 f#5:.5 e5 d#5:.25 c#5 d#5:1 |';
const _springBBass = 'e3:.5 e3 e3 e3 a2 e3 e3 e3 | e3 e3 e3 e3 a2 e3 e3 e3 | '
    'a2 e3 e3 a2 e3 a2 b2 b2 |';

/// Spring comes in, birds and all; a storm breaks and passes.
final spring = Score(
  id: 'spring',
  meter: 4,
  room: 0.35,
  passages: const [
    Passage(
      bars: 1,
      bpm: 104,
      loud: 0.6,
      tune: Line(Voice.strings, 'r:3.5 e5:.5 |'),
      others: [
        Line(Voice.harp, 'e3:.25 b3 e4 g#4 b4 e5 g#5 b5:2.25 |', volume: 0.8),
      ],
    ),
    Passage(
      bars: 3,
      bpm: 104,
      loud: 0.78,
      tune: Line(Voice.strings,
          '$_springA g#5:.5 a5:.25 b5 a5:.5 g#5 f#5 d#5 b4 e5 |'),
      others: [
        Line(Voice.strings,
            '$_springALow e5:.5 f#5:.25 g#5 f#5:.5 e5 d#5 b4 f#4 b4 |',
            volume: 0.6),
        Line(
            Voice.strings,
            'e3:.5 e3 e3 e3 e3 e3 e3 e3 | e3 e3 e3 e3 e3 e3 e3 e3 | '
            'e3 e3 e3 e3 b2 b2 b2 e3 |',
            volume: 0.7),
        Line(Voice.harp, 'e3+b3+e4:1 b3+e4 e3+b3+e4 b3+e4 |', volume: 0.4),
      ],
    ),
    // The same from further away.
    Passage(
      bars: 3,
      bpm: 104,
      loud: 0.45,
      tune: Line(Voice.strings,
          '$_springA g#5:.5 a5:.25 b5 a5:.5 g#5 f#5:1.5 e5:.5 |'),
      others: [
        Line(Voice.strings,
            '$_springALow e5:.5 f#5:.25 g#5 f#5:.5 e5 d#5:1.5 b4:.5 |',
            volume: 0.6),
        Line(Voice.pizzicato,
            'e3:1 e3 e3 e3 | e3 e3 e3 e3 | e3 e3 b2 b2:.5 e3 |',
            volume: 0.7),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 106,
      loud: 0.82,
      tune: Line(Voice.strings, '$_springB e5:4 |'),
      others: [
        Line(Voice.strings, '$_springBLow b4:4 |', volume: 0.6),
        Line(Voice.strings, '$_springBBass e3:.5 e3 b2 b2 e3:2 |', volume: 0.8),
        Line(
            Voice.harp,
            'e3+b3+e4:1 b3+e4 a3+e4 b3+e4 | '
            'e3+b3+e4:1 b3+e4 a3+e4 b3+e4 | '
            'a3+e4:1 b3+e4 b3+e4 b3+d#4 | e3+b3+e4:4 |',
            volume: 0.4),
      ],
    ),
    // Birds call one another.
    Passage(
      bars: 6,
      bpm: 100,
      loud: 0.5,
      tune: Line(
        Voice.flute,
        'b5:.5 b5 b5:1 r:.5 b5:.125 c#6 b5 c#6 b5:1 | '
        'g#5:.125 a5 g#5 a5 g#5 a5 g#5 a5 g#5:1 r:.5 b5 b5:1 | '
        'c#6:.25 d#6 e6 d#6 c#6 b5 a5 g#5 f#5 e5:.75 '
        'b5:.125 a5 g#5 f#5 e5:.5 | '
        'b5:.125 a5 g#5 f#5 e5:.5 b5:.125 a5 g#5 f#5 e5:.5 b5 b5 b5 b5 | '
        'c#6:.25 d#6 e6 d#6 c#6 b5 a5 g#5 f#5 e5:1.75 | '
        'e6:.5 e6 e6 e6 e6:.125 f#6 e6 f#6 e6 f#6 e6 f#6 e6:1 |',
      ),
      others: [
        Line(
          Voice.flute,
          'r:1.5 e6:.25 e6 e6:.5 r:1.5 | r:2 e6:.125 f#6 e6 f#6 e6:.5 r:1 | '
          'g#5:.5 r:1.5 g#5:.5 r:1.5 | r:4 | r:2.5 g#5:.25 g#5 g#5:.5 r | '
          'g#5:.125 a5 g#5 a5 g#5:.5 r:1 g#5:.125 a5 g#5 a5 g#5:1.5 |',
          volume: 0.55,
        ),
        Line(Voice.harp, 'e3:.5 b3 e4 g#4 b4 g#4 e4 b3 |', volume: 0.45),
        Line(Voice.strings, 'e3+b3:4 |', volume: 0.4),
      ],
    ),
    // The storm.
    Passage(
      bars: 4,
      bpm: 116,
      loud: 0.8,
      loudTo: 1,
      tune: Line(
        Voice.strings,
        'e4:.125 e4 e4 e4 e4 e4 e4 e4 e4 e4 e4 e4 e4 e4 e4 e4 '
        'e4 f#4 g4 a4 b4 c5 d5 e5 e5:1 | '
        'b3:.125 b3 b3 b3 b3 b3 b3 b3 b3 b3 b3 b3 b3 b3 b3 b3 '
        'b3 c#4 d#4 e4 f#4 g4 a4 b4 b4:1 | '
        'g5:.25 e5 b4 g4 g5 e5 b4 g4 f#5 d#5 b4 a4 f#5 d#5 b4 a4 | '
        'e5 b4 g4 e4 g4 e4 b3 g3 b3:.125 b3 b3 b3 b3 b3 b3 b3 b3:1 |',
      ),
      others: [
        Line(
          Voice.strings,
          'e3:.125 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3 e3:2 | '
          'b2:.125 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2 b2:2 | '
          'e3:2 b2 | e3 b2 |',
          volume: 0.8,
        ),
        Line(
            Voice.timpani,
            'e2:.125 e2 e2 e2 e2 e2 e2 e2 e2:1 r:2 | '
            'b1:.125 b1 b1 b1 b1 b1 b1 b1 b1:1 r:2 | '
            'e2:2 b1 | e2 b1:.25 b1 b1 b1 b1:1 |',
            volume: 0.7),
      ],
      drums: [Beat(Drum.cymbal, '..X...X.X...X...', bars: 4, volume: 0.6)],
    ),
    // It is over: one bird, then all of them.
    Passage(
      bars: 2,
      bpm: 92,
      bpmTo: 104,
      loud: 0.45,
      tune: Line(
        Voice.flute,
        'r:1 b5:.125 c#6 b5 c#6 b5:.5 r:.5 b5:.125 c#6 b5 c#6 b5:.5 r:.5 | '
        'g#5:.125 a5 g#5 a5 g#5:.5 b5:.125 c#6 b5 c#6 b5:.5 '
        'e6:.125 f#6 e6 f#6 e6:1 e5:.5 |',
      ),
      others: [
        Line(Voice.harp, 'e3:.5 b3 e4 g#4 b4 g#4 e4 b3 |', volume: 0.5),
      ],
    ),
    Passage(
      bars: 3,
      bpm: 106,
      loud: 0.88,
      tune: Line(Voice.strings,
          '$_springA g#5:.5 a5:.25 b5 a5:.5 g#5 f#5:1.5 e5:.5 |'),
      others: [
        Line(Voice.strings,
            '$_springALow e5:.5 f#5:.25 g#5 f#5:.5 e5 d#5:1.5 b4:.5 |',
            volume: 0.6),
        Line(
            Voice.flute, '$_springA g#5:.5 a5:.25 b5 a5:.5 g#5 f#5:1.5 e5:.5 |',
            shift: 12, volume: 0.35),
        Line(
            Voice.strings,
            'e3:.5 e3 e3 e3 e3 e3 e3 e3 | e3 e3 e3 e3 e3 e3 e3 e3 | '
            'e3 e3 e3 e3 b2 b2 b2 b2 |',
            volume: 0.8),
        Line(Voice.harp, 'e3+b3+e4:1 b3+e4 e3+b3+e4 b3+e4 |', volume: 0.5),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 106,
      bpmTo: 98,
      loud: 1,
      tune: Line(Voice.strings, '$_springB e5:4 |'),
      others: [
        Line(Voice.strings, '$_springBLow g#4+b4:4 |', volume: 0.65),
        Line(Voice.flute, '$_springB e5:4 |', shift: 12, volume: 0.4),
        Line(Voice.strings, '$_springBBass e2+e3:4 |', volume: 0.9),
        Line(
            Voice.harp,
            'e3+b3+e4:1 b3+e4 a3+e4 b3+e4 | '
            'e3+b3+e4:1 b3+e4 a3+e4 b3+e4 | '
            'a3+e4:1 b3+e4 b3+e4 b3+d#4 | e3:.125 b3 e4 g#4 b4 e5:3.375 |',
            volume: 0.5),
      ],
    ),
  ],
);

// --- Ode to Joy, from the Ninth Symphony (Beethoven, 1824) ----------------

const _joyA = 'f#4:1 f#4 g4 a4 | a4 g4 f#4 e4 | d4 d4 e4 f#4 | '
    'f#4:1.5 e4:.5 e4:2 | f#4:1 f#4 g4 a4 | a4 g4 f#4 e4 | '
    'd4 d4 e4 f#4 | e4:1.5 d4:.5 d4:2 |';
const _joyB = 'e4:1 e4 f#4 d4 | e4 f#4:.5 g4 f#4:1 d4 | '
    'e4 f#4:.5 g4 f#4:1 e4 | d4 e4 a3 f#4:2 f#4:1 g4 a4 | '
    'a4 g4 f#4 e4 | d4 d4 e4 f#4 | e4:1.5 d4:.5 d4:2 |';
const _joyABass = 'd3:2 d3 | d3 a2 | b2 d3 | a2:1 b2 c#3 a2 | '
    'd3:2 d3 | d3 a2 | b2 g2 | a2 d3 |';
const _joyBBass = 'a2:2 d3 | a2 d3 | a2 a#2 | b2:1 e3 a2:2 | '
    'd3:2 d3 | d3 a2 | b2 g2 | a2 d3 |';
const _joyAChords = 'f#3+a3+d4:2 f#3+a3+d4 | f#3+a3+d4 e3+a3+c#4 | '
    'f#3+b3+d4 f#3+a3+d4 | e3+a3+c#4 e3+a3+c#4 | '
    'f#3+a3+d4:2 f#3+a3+d4 | f#3+a3+d4 e3+a3+c#4 | '
    'f#3+b3+d4 g3+b3+e4 | e3+a3+c#4 f#3+a3+d4 |';
const _joyBChords = 'e3+a3+c#4:2 f#3+a3+d4 | e3+a3+c#4 f#3+a3+d4 | '
    'e3+a3+c#4 f#3+a#3+c#4 | f#3+b3+d4:1 g#3+b3+d4 e3+a3+c#4:2 | '
    'f#3+a3+d4:2 f#3+a3+d4 | f#3+a3+d4 e3+a3+c#4 | '
    'f#3+b3+d4 g3+b3+e4 | e3+a3+c#4 f#3+a3+d4 |';

/// One voice in the dark, then more and more, until everyone is singing.
final odeToJoyShow = Score(
  id: 'ode_to_joy',
  meter: 4,
  room: 0.45,
  passages: const [
    Passage(
      bars: 8,
      bpm: 126,
      loud: 0.35,
      tune: Line(Voice.strings, _joyA, shift: -12),
      others: [Line(Voice.pizzicato, _joyA, shift: -12, volume: 0.5)],
    ),
    Passage(
      bars: 8,
      bpm: 128,
      loud: 0.5,
      tune: Line(Voice.strings, _joyA),
      others: [
        Line(Voice.bass, _joyABass, volume: 0.8),
        Line(
          Voice.reed,
          'd3:.5 f#3 a3 d4 b3 d4 a3 f#3 | d3 f#3 a3 d4 c#4 b3 a3 g3 | '
          'f#3 b3 d4 b3 a3 f#3 a3 d4 | c#4 a3 e3 a3 c#4 b3 a3 g3 | '
          'f#3 a3 d4 a3 b3 d4 a3 f#3 | d3 f#3 a3 d4 c#4 b3 a3 g3 | '
          'f#3 b3 d4 b3 g3 b3 e4 d4 | c#4 b3 a3 g3 f#3:2 |',
          volume: 0.35,
        ),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 132,
      loud: 0.62,
      loudTo: 0.75,
      tune: Line(Voice.strings, _joyB),
      others: [
        Line(Voice.flute, _joyB, shift: 12, volume: 0.6),
        Line(Voice.bass, _joyBBass),
        Line(Voice.strings, _joyBChords, volume: 0.5),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 138,
      loud: 0.9,
      tune: Line(Voice.brass, _joyA, shift: 12),
      others: [
        Line(Voice.strings, _joyA, shift: 12, volume: 0.8),
        Line(Voice.choir, _joyAChords, shift: 12, volume: 0.7),
        Line(Voice.strings, _joyABass, volume: 0.8),
        Line(Voice.timpani, 'd2:1 r a2 r | d2 r a2 a2 |', volume: 0.6),
      ],
      drums: [
        Beat(Drum.cymbal, 'X.......', bars: 4, volume: 0.8),
        Beat(Drum.snare, 'x.xxx.x.', volume: 0.35),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 142,
      loud: 0.95,
      loudTo: 1,
      tune: Line(Voice.brass, _joyB, shift: 12),
      others: [
        Line(Voice.strings, _joyB, shift: 24, volume: 0.6),
        Line(Voice.choir, _joyBChords, shift: 12, volume: 0.8),
        Line(Voice.strings, _joyBBass, volume: 0.9),
        Line(Voice.timpani, 'a2:1 r d2 r | a2 r d2 d2 |', volume: 0.7),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...', bars: 2, volume: 0.8),
        Beat(Drum.snare, 'x.xxx.x.', volume: 0.45),
      ],
    ),
    Passage(
      bars: 6,
      bpm: 168,
      loud: 1,
      tune: Line(
        Voice.brass,
        'd5:.5 e5 f#5 g5 a5:1 a5 | b5 a5 g5 f#5 | '
        'd5:.5 e5 f#5 g5 a5:1 a5 | b5 a5 c#6 a5 | '
        'd6 a5 f#5 a5 | d5+f#5+a5+d6:4 |',
      ),
      others: [
        Line(
          Voice.strings,
          'd4:.5 e4 f#4 g4 a4:1 a4 | b4 a4 g4 f#4 | '
          'd4:.5 e4 f#4 g4 a4:1 a4 | b4 a4 c#5 a4 | '
          'd5 a4 f#4 a4 | d4+f#4+a4+d5:4 |',
          volume: 0.8,
        ),
        Line(
            Voice.choir,
            'f#4+a4+d5:4 | g4+b4+d5:2 e4+a4+c#5 | '
            'f#4+a4+d5:4 | g4+b4+d5:2 e4+a4+c#5 | f#4+a4+d5:4 | '
            'f#4+a4+d5:4 |',
            volume: 0.7),
        Line(Voice.bass, 'd3:2 d3 | g2 a2 | d3 d3 | g2 a2 | d3 a2 | d2:4 |'),
        Line(
            Voice.timpani,
            'd2:1 a2 d2 a2 | d2 d2 a2 a2 | d2 a2 d2 a2 | '
            'd2 d2 a2 a2 | d2:.5 d2 d2 d2 a2 a2 a2 a2 | d2:4 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X.X.X.X.X.X.', bars: 6, volume: 0.9),
        Beat(Drum.kick, 'x.x.x.x.x.x.x.x.x.x.x...', bars: 6),
      ],
    ),
  ],
);

// --- The Blue Danube (Johann Strauss II, 1866) ----------------------------

const _danube = 'd4:1 f#4 a4 | a4:5 r:1 | r:2 d4:1 | d4 f#4 a4 | a4:5 r:1 | '
    'r:2 c#4:1 | c#4 e4 b4 | b4:5 r:1 | r:2 c#4:1 | c#4 e4 b4 | b4:5 r:1 | '
    'r:2 d4:1 |';
const _danubeEcho = 'r:3 | r:2 f#5+a5:1 | f#5+a5 r d5+f#5 | d5+f#5 r:2 | '
    'r:3 | r:2 g5+a5:1 | g5+a5 r c#5+g5 | c#5+g5 r:2 | '
    'r:3 | r:2 g5+b5:1 | g5+b5 r c#5+g5 | c#5+g5 r:2 | '
    'r:3 | r:2 f#5+b5:1 | f#5+b5 r d5+f#5 | d5+f#5 r:2 |';
const _danubeOom = 'r:1 f#3+a3+d4 f#3+a3+d4 | r f#3+a3+d4 f#3+a3+d4 | '
    'r f#3+a3+d4 f#3+a3+d4 | r f#3+a3+d4 f#3+a3+d4 | '
    'r g3+a3+c#4 g3+a3+c#4 | r g3+a3+c#4 g3+a3+c#4 | '
    'r g3+a3+c#4 g3+a3+c#4 | r g3+a3+c#4 g3+a3+c#4 | '
    'r g3+a3+c#4 g3+a3+c#4 | r g3+a3+c#4 g3+a3+c#4 | '
    'r g3+a3+c#4 g3+a3+c#4 | r g3+a3+c#4 g3+a3+c#4 | '
    'r f#3+a3+d4 f#3+a3+d4 | r f#3+a3+d4 f#3+a3+d4 | '
    'r f#3+a3+d4 f#3+a3+d4 | r f#3+a3+d4 f#3+a3+d4 |';
const _danubeBass = 'd3:3 | a2 | d3 | a2 | e3 | a2 | e3 | a2 | '
    'a2 | e3 | a2 | e3 | d3 | a2 | d3 | a2 |';
const _danubeRise = 'd4:1 f#4 a4 | d5:5 r:1 | r:2 d4:1 | d4 f#4 a4 | '
    'd5:5 r:1 | r:2 e4:1 | e4 g4 b4 | b4:4 g#4:1 a4 | f#5:4 d5:1 f#4 | '
    'f#4:2 e4:1 | b4:2 a4:1 |';
const _danubeRiseEcho = 'r:3 | r:2 a5+d6:1 | a5+d6 r f#5+a5 | f#5+a5 r:2 | '
    'r:3 | r:2 b5+d6:1 | b5+d6 r e5+b5 | e5+b5 r:2 | '
    'r:3 | r:3 | r:3 | r:3 | r:3 | r:3 | r:3 | r:3 |';
const _danubeRiseOom = 'r:1 a3+d4+f#4 a3+d4+f#4 | r a3+d4+f#4 a3+d4+f#4 | '
    'r a3+d4+f#4 a3+d4+f#4 | r a3+d4+f#4 a3+d4+f#4 | '
    'r a3+d4+f#4 a3+d4+f#4 | r b3+d4+g4 b3+d4+g4 | '
    'r b3+d4+g4 b3+d4+g4 | r b3+d4+g4 b3+d4+g4 | '
    'r g3+b3+e4 g3+b3+e4 | r g3+a3+c#4 g3+a3+c#4 | '
    'r g3+a3+c#4 g3+a3+c#4 | r f#3+a3+d4 f#3+a3+d4 | '
    'r f#3+a3+d4 f#3+a3+d4 | r g3+b3+e4 g3+b3+e4 | '
    'r g3+a3+c#4 g3+a3+c#4 | r f#3+a3+d4 f#3+a3+d4 |';
const _danubeRiseBass = 'f#2:3 | a2 | f#2 | a2 | f#2 | g2 | d3 | g2 | '
    'e3 | a2 | e3 | d3 | a2 | e3 | a2 | d3 |';
const _danubeTurn = 'c#6:1 b5 b5:2 b5:1 a#5 | a#5 b5 b5:2 e5:1 e5 | '
    'f#5:2 e5:2 e5:1 e5 | b5:2 a5:2 d6:1 c#6 | c#6 b5 b5:2 b5:1 c#6 | '
    'e6 d6 d6:2 g#5:1 b5 | b5:2 a5:1 g#5:1.5 f#5:.5 d5 b4 | '
    'f#5 f#5 f#5:1 e5 a4:2 d4:1 |';

/// Round and round a ballroom.
final blueDanube = Score(
  id: 'blue_danube',
  meter: 3,
  room: 0.4,
  passages: const [
    Passage(
      bars: 4,
      bpm: 132,
      loud: 0.35,
      tune: Line(Voice.brass, 'a4:3 | g4 | e4 | r:2 d4:1 |'),
      others: [
        Line(Voice.strings, 'e4+a4:3 | d4+g4 | c#4+e4 | r:3 |', volume: 0.5),
        Line(
            Voice.harp,
            'a3:.5 c#4 e4 a4 c#5 e5 | g3 b3 d4 g4 b4 d5 | '
            'e3 a3 c#4 e4 a4 c#5 | e5:3 |',
            volume: 0.6),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 150,
      bpmTo: 172,
      loud: 0.5,
      loudTo: 0.6,
      tune: Line(Voice.strings, _danube),
      others: [
        Line(Voice.brass, _danube, volume: 0.35),
        Line(Voice.harp, _danubeEcho, volume: 0.8),
        Line(Voice.flute, _danubeEcho, volume: 0.35, short: true),
        Line(Voice.bass, _danubeBass, volume: 0.9),
        Line(Voice.pizzicato, _danubeOom, volume: 0.45),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 176,
      loud: 0.68,
      loudTo: 0.8,
      tune: Line(Voice.strings, '$_danubeRise d4:1 d6 c#6 |'),
      others: [
        Line(Voice.strings, '$_danubeRise d4:1 r:2 |', shift: 12, volume: 0.5),
        Line(Voice.harp, _danubeRiseEcho, volume: 0.8),
        Line(Voice.flute, _danubeRiseEcho, volume: 0.4, short: true),
        Line(Voice.bass, _danubeRiseBass),
        Line(Voice.pizzicato, _danubeRiseOom, volume: 0.5),
      ],
      drums: [Beat(Drum.snare, '.oo', volume: 0.4)],
    ),
    Passage(
      bars: 16,
      bpm: 180,
      loud: 0.75,
      tune: Line(Voice.strings, _danubeTurn),
      others: [
        Line(Voice.flute, _danubeTurn, volume: 0.6),
        Line(
          Voice.bass,
          'e3:3 | b2 | e3 | b2 | a2 | e3 | a2 | e3 | '
          'e3 | b2 | e3 | b2 | a2 | e3 | b2 | a2 |',
        ),
        Line(
          Voice.strings,
          'r:1 g#3+d4+e4 g#3+d4+e4 | r g#3+d4+e4 g#3+d4+e4 | '
          'r g#3+d4+e4 g#3+d4+e4 | r g#3+d4+e4 g#3+d4+e4 | '
          'r a3+c#4+e4 a3+c#4+e4 | r a3+c#4+e4 a3+c#4+e4 | '
          'r a3+c#4+e4 a3+c#4+e4 | r a3+c#4+e4 a3+c#4+e4 | '
          'r g#3+d4+e4 g#3+d4+e4 | r g#3+d4+e4 g#3+d4+e4 | '
          'r g#3+d4+e4 g#3+d4+e4 | r g#3+d4+e4 g#3+d4+e4 | '
          'r a3+c#4+e4 a3+c#4+e4 | r g#3+b3+d4 g#3+b3+d4 | '
          'r g#3+b3+d4 g#3+b3+d4 | r a3+c#4+e4 a3+c#4+e4 |',
          volume: 0.5,
          short: true,
        ),
      ],
      drums: [
        Beat(Drum.snare, '.xx', volume: 0.3),
        Beat(Drum.tambourine, 'x..', volume: 0.35),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 182,
      loud: 0.9,
      loudTo: 1,
      tune: Line(Voice.strings, '$_danubeRise d4:2 r:1 |', shift: 12),
      others: [
        Line(Voice.brass, '$_danubeRise d4:2 r:1 |', volume: 0.9),
        Line(Voice.flute, _danubeRiseEcho, volume: 0.6, short: true),
        Line(Voice.harp, _danubeRiseEcho, volume: 0.8),
        Line(Voice.bass, _danubeRiseBass),
        Line(Voice.strings, _danubeRiseOom, volume: 0.55, short: true),
        Line(Voice.timpani, 'd2:3 | a2 |', volume: 0.5),
      ],
      drums: [
        Beat(Drum.snare, '.xx', volume: 0.5),
        Beat(Drum.kick, 'x..', volume: 0.7),
        Beat(Drum.cymbal, 'X...........', bars: 4, volume: 0.8),
      ],
    ),
    Passage(
      bars: 6,
      bpm: 190,
      loud: 1,
      tune: Line(
        Voice.strings,
        'd5:1 f#5 a5 | d6:3 | a5:1 f#5 d5 | a4:3 | '
        'd5+f#5+a5+d6:1 r d5+f#5+a5+d6 | d5+f#5+a5+d6:3 |',
      ),
      others: [
        Line(
          Voice.brass,
          'd4:1 f#4 a4 | d5:3 | a4:1 f#4 d4 | a3:3 | '
          'd4+f#4+a4:1 r d4+f#4+a4 | d4+f#4+a4+d5:3 |',
        ),
        Line(Voice.bass, 'd3:3 | a2 | d3 | a2 | d3:2 d3:1 | d2:3 |'),
        Line(Voice.timpani, 'd2:3 | a2 | d2 | a2:1 a2 a2 | d2:2 d2:1 | d2:3 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X.....X.....X.X...', bars: 6),
        Beat(Drum.kick, 'x..x..x..x..x.xx..', bars: 6),
      ],
    ),
  ],
);

// --- The Radetzky March (Johann Strauss I, 1848) --------------------------

const _radetzkyA = 'f#5:1 f#5:.5 f5 f#5:1 f#5:.5 f5 | f#5:1 e5 d5 f#5:.5 f5 | '
    'f#5:1 f#5:.5 f5 f#5:1 f#5:.5 f5 | f#5:1 b5 a5 a5:.5 f#5 | '
    'g5:1 b5 a5 a5:.5 e5 | f#5:1 b5 a5 a5:.5 f#5 | e5:1 c#6 d5 b5 | '
    'e5 a5:.5 g#5 a5 b5 a5 g5 | '
    'f#5:1 f#5:.5 f5 f#5:1 f#5:.5 f5 | f#5:1 e5 d5 f#5:.5 f5 | '
    'f#5:1 f#5:.5 f5 f#5:1 f#5:.5 f5 | f#5:1 b5 a5 a5:.5 f#5 | '
    'g#5:1 f#6 e6:3 e6:1 d6:2 | c#6:1.5 b5:.5 a5 g5 f#5 e5 |';
const _radetzkyABass = 'd3:1 r a2 r | d3 r a2 r | d3 r a2 r | d3 r a2 r | '
    'a2 r e3 r | d3 r a2 r | a2 r e3 r | a2 r e3 r | '
    'd3 r a2 r | d3 r a2 r | d3 r a2 r | d3 r a2 r | '
    'e3 r e3 r | a2 r d3 r | a2 r a2 r | d3 r d3 r |';
const _radetzkyAChords = 'r:1 f#3+a3+d4 r f#3+a3+d4 | '
    'r g3+a3+c#4 r f#3+a3+d4 | r f#3+a3+d4 r f#3+a3+d4 | '
    'r f#3+a3+d4 r f#3+a3+d4 | r g3+a3+c#4 r g3+a3+c#4 | '
    'r f#3+a3+d4 r f#3+a3+d4 | r g3+a3+c#4 r g3+b3+d4 | '
    'r g3+a3+c#4 r g3+a3+c#4 | '
    'r f#3+a3+d4 r f#3+a3+d4 | r g3+a3+c#4 r f#3+a3+d4 | '
    'r f#3+a3+d4 r f#3+a3+d4 | r f#3+a3+d4 r f#3+a3+d4 | '
    'r g#3+b3+d4 r g#3+b3+d4 | r a3+c#4+e4 r f#3+a3+d4 | '
    'r g3+a3+c#4 r g3+a3+c#4 | r f#3+a3+d4 r f#3+a3+d4 |';
const _radetzkyB = 'd6:1 d6:.5 c#6 d6:1 d6:.5 c#6 | d6:1 g6 b5 d6:.5 c#6 | '
    'd6:1 d6:.5 c#6 d6:1 d6:.5 c#6 | d6:1 f#6 a5 a5 | '
    'a5:2 g5:1 b5 | b5:2 a5:1 d6 | c#6 c#6:.5 b5 a5:1 g5 | '
    'b5 c#6:.5 a5 g5:1 e5 | a5:2 g5:1 b5 | b5:2 a5 | '
    'c#6:1 c#6:.5 a#5 b5:1 d6 | c#6 c#6:.5 a#5 b5:1 d6 | '
    'f#6 f#6:.5 f#6 f#6:1 f#6:.5 f#6 | f#6:1 f#6:.5 f#6 f#6:1 f#6:.5 f#6 | '
    'c#6:1 f#5:.5 f5 f#5:1 f#5:.5 e5 | f#5:1 f#5:.5 f5 f#5:1 f#5:.5 f5 |';

/// Everyone claps along.
final radetzkyMarch = Score(
  id: 'radetzky_march',
  meter: 4,
  passages: const [
    Passage(
      bars: 4,
      bpm: 200,
      loud: 0.9,
      tune: Line(
        Voice.brass,
        'd6:.5 d6 d6:1 d6:.5 d6 d6:1 | f#6 e6 d6:1.5 c#6:.5 | '
        'b5 a#5 b5 c#6 d6:1 e6 | a5:3 f#5:.5 f5 |',
      ),
      others: [
        Line(
          Voice.strings,
          'd5:.5 d5 d5:1 d5:.5 d5 d5:1 | f#5 e5 d5:1.5 c#5:.5 | '
          'b4 a#4 b4 c#5 d5:1 e5 | a4:3 r:1 |',
          volume: 0.8,
        ),
        Line(Voice.bass, 'd3:2 d3 | d3 a2 | g2 e3 | a2:1 a2 a2 r |'),
      ],
      drums: [
        Beat(Drum.snare, 'xxx.xxx.', volume: 0.7),
        Beat(Drum.cymbal, 'X...', bars: 4),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 204,
      loud: 0.55,
      tune: Line(Voice.strings, '$_radetzkyA d5:1 d5 d5 f#5:.5 f5 |',
          short: true),
      others: [
        Line(Voice.bass, _radetzkyABass, volume: 0.9),
        Line(Voice.pizzicato, _radetzkyAChords, volume: 0.6),
      ],
      drums: [Beat(Drum.clap, 'o.o.', volume: 0.7)],
    ),
    Passage(
      bars: 16,
      bpm: 206,
      loud: 0.88,
      tune: Line(Voice.strings, '$_radetzkyA d5:1 d5 d5 d6:.5 c#6 |',
          short: true),
      others: [
        Line(Voice.flute, '$_radetzkyA d5:1 d5 d5 r |',
            shift: 12, volume: 0.5, short: true),
        Line(Voice.brass, '$_radetzkyA d5:1 d5 d5 r |',
            shift: -12, volume: 0.7, short: true),
        Line(Voice.bass, _radetzkyABass),
        Line(Voice.brass, _radetzkyAChords, volume: 0.5, short: true),
      ],
      drums: [
        Beat(Drum.clap, 'X.X.'),
        Beat(Drum.kick, 'x.x.', volume: 0.7),
        Beat(Drum.snare, '..x...xx', volume: 0.6),
        Beat(Drum.cymbal, 'X...', bars: 8, volume: 0.8),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 206,
      loud: 0.62,
      loudTo: 0.8,
      tune: Line(Voice.flute, _radetzkyB),
      others: [
        Line(Voice.strings, _radetzkyB, volume: 0.6, short: true),
        Line(
          Voice.bass,
          'g2:1 r d3 r | g2 r d3 r | d3 r a2 r | d3 r a2 r | '
          'e3 r a2 r | d3 r a2 r | a2 r e3 r | a2 r e3 r | '
          'a2 r e3 r | d3 r a2 r | f#3 r b2 r | f#3 r b2 r | '
          'f#3 r c#3 r | f#3 r c#3 r | f#3 r a2 r | a2 r a2 r |',
        ),
        Line(
          Voice.pizzicato,
          'r:1 g3+b3+d4 r g3+b3+d4 | r g3+b3+d4 r g3+b3+d4 | '
          'r f#3+a3+d4 r f#3+a3+d4 | r f#3+a3+d4 r f#3+a3+d4 | '
          'r g3+b3+e4 r g3+a3+c#4 | r f#3+a3+d4 r f#3+a3+d4 | '
          'r g3+a3+c#4 r g3+a3+c#4 | r g3+a3+c#4 r g3+a3+c#4 | '
          'r g3+a3+c#4 r g3+a3+c#4 | r f#3+a3+d4 r f#3+a3+d4 | '
          'r a#3+c#4+e4 r b3+d4+f#4 | r a#3+c#4+e4 r b3+d4+f#4 | '
          'r a#3+c#4+f#4 r a#3+c#4+f#4 | r a#3+c#4+f#4 r a#3+c#4+f#4 | '
          'r a#3+c#4+f#4 r f#3+a3+d4 | r g3+a3+c#4 r g3+a3+c#4 |',
          volume: 0.6,
        ),
      ],
      drums: [
        Beat(Drum.clap, 'o.o.', volume: 0.6),
        Beat(Drum.tambourine, '.x.x', volume: 0.4),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 210,
      loud: 1,
      tune: Line(Voice.strings, '$_radetzkyA d5:1 d5 d5 r |', short: true),
      others: [
        Line(Voice.flute, '$_radetzkyA d5:1 d5 d5 r |',
            shift: 12, volume: 0.6, short: true),
        Line(Voice.brass, '$_radetzkyA d5:1 d5 d5 r |',
            shift: -12, volume: 0.9, short: true),
        Line(Voice.bass, _radetzkyABass),
        Line(Voice.brass, _radetzkyAChords, volume: 0.6, short: true),
        Line(Voice.timpani, 'd2:2 a2 |', volume: 0.5),
      ],
      drums: [
        Beat(Drum.clap, 'X.X.'),
        Beat(Drum.kick, 'X.X.', volume: 0.8),
        Beat(Drum.snare, 'x.xxx.xx', volume: 0.6),
        Beat(Drum.cymbal, 'X...', bars: 4, volume: 0.9),
      ],
    ),
    Passage(
      bars: 2,
      bpm: 206,
      loud: 1,
      tune: Line(
          Voice.strings, 'd5+f#5+a5:1 a5:.5 a5 a5:1 a5 | d5+f#5+a5+d6:2 r:2 |'),
      others: [
        Line(
            Voice.brass, 'd4+f#4+a4:1 a4:.5 a4 a4:1 a4 | d4+f#4+a4+d5:2 r:2 |'),
        Line(Voice.bass, 'd3:1 a2 a2 a2 | d2:2 r |'),
        Line(Voice.timpani, 'd2:1 a2:.5 a2 a2:1 a2 | d2:2 r |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...X...', bars: 2),
        Beat(Drum.kick, 'X.xxX...', bars: 2),
      ],
    ),
  ],
);

// --- Carol of the Bells (Shchedryk, Mykola Leontovych, 1916) --------------

const _bell = 'bb5:1 a5:.5 bb5 g5:1 |';
const _bellHigh = 'd6:1 c6:.5 d6 bb5:1 |';
const _bellCall = 'g6:1 g6:.5 g6 f6 eb6 | d6:1 d6:.5 d6 c6 bb5 | '
    'c6:1 c6:.5 c6 d6 c6 | g5:1 g5:.5 g5 g5:1 |';
const _bellRun = 'd5:.5 e5 f#5 g5 a5 bb5 | c6 d6 c6:1 bb5 |';
const _bellStrokes = 'eb4+g4+c5:1 eb4+g4+c5:.5 eb4+g4+c5 eb4+g4+c5:1 | '
    'd4+g4+d5 d4+g4+d5:.5 d4+g4+d5 d4+g4+d5:1 | '
    'eb4+g4+eb5 eb4+g4+eb5:.5 eb4+g4+eb5 eb4+g4+eb5:1 | '
    'd4+g4+d5 d4+g4+d5:.5 d4+g4+d5 d4+g4+d5:1 |';
const _bellCallChords = 'g4+bb4+eb5:2 g4+c5:1 | g4+bb4+d5:3 | '
    'eb4+g4+c5:2 f#4+a4:1 | d4+g4+bb4:3 |';

/// Bells answer bells, one more voice every time round.
final carolOfTheBells = Score(
  id: 'carol_of_the_bells',
  meter: 3,
  room: 0.5,
  passages: const [
    Passage(
      bars: 4,
      bpm: 150,
      loud: 0.35,
      tune: Line(Voice.celesta, _bell),
    ),
    Passage(
      bars: 4,
      bpm: 152,
      loud: 0.45,
      tune: Line(Voice.celesta, _bell),
      others: [
        Line(Voice.strings, 'g4:3 | f4 | eb4 | d4 |', volume: 0.6),
        Line(Voice.pizzicato, _bell, shift: -12, volume: 0.4),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 152,
      loud: 0.55,
      tune: Line(Voice.celesta, _bell),
      others: [
        Line(Voice.strings, 'g4:3 | f4 | eb4 | d4 |', volume: 0.7),
        Line(Voice.choir, 'eb4:3 | d4 | c4 | g3 |', volume: 0.7),
        Line(Voice.strings, 'eb3:3 | d3 | c3 | g2 |', volume: 0.7),
        Line(Voice.pizzicato, _bell, shift: -12, volume: 0.5),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 152,
      loud: 0.7,
      tune: Line(Voice.celesta, _bell),
      others: [
        Line(Voice.strings, _bell, volume: 0.45, short: true),
        Line(Voice.strings, _bellStrokes, volume: 0.6, short: true),
        Line(Voice.bass, 'c3:1 r c3 | g2 r g2 | c3 r c3 | g2 r g2 |'),
      ],
      drums: [Beat(Drum.tambourine, 'x.xxx.', volume: 0.4)],
    ),
    Passage(
      bars: 4,
      bpm: 154,
      loud: 0.82,
      tune: Line(Voice.chimes, _bellHigh),
      others: [
        Line(Voice.strings, _bellHigh, volume: 0.7, short: true),
        Line(Voice.strings, _bell, volume: 0.5, short: true),
        Line(Voice.choir, 'd5:3 | e5 | f5:1 eb5 d5 | g5:.5 f5 eb5:1 d5 |',
            volume: 0.6),
        Line(Voice.brass, 'g3+d4:3 | g3+e4 | g3+f4 | g3+eb4 |', volume: 0.5),
        Line(Voice.bass, 'g2:1 r g2 |'),
      ],
      drums: [
        Beat(Drum.tambourine, 'x.xxx.', volume: 0.5),
        Beat(Drum.cymbal, 'x...........', bars: 4, volume: 0.6),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 154,
      loud: 0.95,
      tune: Line(Voice.brass, _bellCall),
      others: [
        Line(Voice.strings, _bellCall, volume: 0.8),
        Line(Voice.celesta, _bell, shift: 12, volume: 0.6),
        Line(Voice.choir, _bellCallChords, volume: 0.7),
        Line(Voice.bass, 'eb3:2 c3:1 | g2:3 | c3:2 d3:1 | g2:3 |'),
        Line(Voice.timpani, 'g2:3 |', volume: 0.6),
      ],
      drums: [
        Beat(Drum.kick, 'x..', volume: 0.8),
        Beat(Drum.cymbal, 'X.....', bars: 2, volume: 0.8),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 154,
      loud: 0.8,
      tune: Line(Voice.strings, _bellRun),
      others: [
        Line(Voice.flute, _bellRun, shift: 12, volume: 0.5),
        Line(Voice.celesta, _bell, volume: 0.7),
        Line(Voice.brass, 'd3+d4:3 | d3+f#4:2 g3+g4:1 |', volume: 0.6),
      ],
      drums: [Beat(Drum.snare, 'x.xxxx', volume: 0.35)],
    ),
    Passage(
      bars: 4,
      bpm: 154,
      loud: 0.55,
      tune: Line(Voice.celesta, _bell),
      others: [
        Line(Voice.strings, 'd5:3 | c5 | f5 | eb5 |', volume: 0.4),
        Line(Voice.strings, 'f4:3 | eb4 | d4 | c4 |', volume: 0.5),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 156,
      loud: 0.68,
      loudTo: 0.85,
      tune: Line(Voice.chimes, _bell),
      others: [
        Line(Voice.strings, _bell, volume: 0.7, short: true),
        Line(Voice.strings, 'g4:3 | f4 | eb4 | d4 |', volume: 0.7),
        Line(Voice.brass, 'eb4:3 | d4 | c4 | g3 |', volume: 0.6),
        Line(Voice.bass, 'eb3:1 r eb3 | d3 r d3 | c3 r c3 | g2 r g2 |'),
      ],
      drums: [
        Beat(Drum.kick, 'x..', volume: 0.7),
        Beat(Drum.snare, '.xx', volume: 0.5),
        Beat(Drum.tambourine, 'x.xxx.', volume: 0.5),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 158,
      loud: 0.92,
      tune: Line(Voice.chimes, _bellHigh),
      others: [
        Line(Voice.strings, _bellHigh, volume: 0.8, short: true),
        Line(Voice.flute, _bellHigh, shift: 12, volume: 0.4, short: true),
        Line(Voice.brass, _bell, volume: 0.6, short: true),
        Line(Voice.choir, 'd5:3 | e5 | f5:1 eb5 d5 | g5:.5 f5 eb5:1 d5 |',
            volume: 0.7),
        Line(Voice.bass, 'g2:1 r g2 |'),
      ],
      drums: [
        Beat(Drum.kick, 'x..', volume: 0.8),
        Beat(Drum.snare, '.xx', volume: 0.6),
        Beat(Drum.cymbal, 'X...........', bars: 4, volume: 0.8),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 158,
      loud: 1,
      tune: Line(Voice.brass, _bellCall),
      others: [
        Line(Voice.strings, _bellCall, volume: 0.9),
        Line(Voice.celesta, _bell, shift: 12, volume: 0.7),
        Line(Voice.chimes, _bell, volume: 0.5),
        Line(Voice.choir, _bellCallChords, volume: 0.8),
        Line(Voice.bass, 'eb3:2 c3:1 | g2:3 | c3:2 d3:1 | g2:3 |'),
        Line(Voice.timpani, 'g2:1 g2 g2 |', volume: 0.6),
      ],
      drums: [
        Beat(Drum.kick, 'x.x', volume: 0.8),
        Beat(Drum.snare, '.xx', volume: 0.7),
        Beat(Drum.cymbal, 'X..', volume: 0.7),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 158,
      loud: 0.85,
      loudTo: 0.6,
      tune: Line(Voice.strings, _bellRun),
      others: [
        Line(Voice.celesta, _bell, volume: 0.8),
        Line(Voice.brass, 'd3+d4:3 | d3+f#4:2 g3+g4:1 |', volume: 0.5),
      ],
    ),
    // They go off one after the other.
    Passage(
      bars: 6,
      bpm: 154,
      bpmTo: 112,
      loud: 0.5,
      loudTo: 0.2,
      tune: Line(
        Voice.celesta,
        'bb5:1 a5:.5 bb5 g5:1 | bb5 a5:.5 bb5 g5:1 | '
        'bb5 a5:.5 bb5 g5:1 | bb5 a5:.5 bb5 g5:1 | g5:3 | r:3 |',
      ),
      others: [
        Line(Voice.strings, 'g3+d4+g4:6 g3+d4+g4:3 g3+d4+g4+bb4:6 r:3 |',
            volume: 0.5),
        Line(Voice.chimes, 'g4:6 g4 g4 |', volume: 0.4),
      ],
    ),
  ],
);

// --- Dance of the Sugar Plum Fairy (Tchaikovsky, The Nutcracker, 1892) ----

const _plum = 'r:.5 g6:.25 e6 g6:.5 f#6 | d#6 e6 d6:.25 d6 d6:.5 | '
    'c#6:.25 c#6 c#6:.5 c6:.25 c6 c6:.5 | b5:.25 e6 c6 e6 b5:1 |';
const _plumLow = 'r:.5 g5:.25 e5 g5:.5 f#5 | c6 b5 g6:.25 g6 g6:.5 | '
    'f#6:.25 f#6 f#6:.5 e6:.25 e6 e6:.5 | d#6:.25 f#6 e6 f#6 d#6:1 |';
const _plumTurn = 'r:.5 e6:.25 c#6 e6:.5 d#6 | r d6:.25 b5 d6:.5 c#6 | '
    'r c6:.25 a5 c6:.5 b5 | r b5:.125 d#6 f#6 b6 e6:1 |';
const _plumPizz = 'e3:.5 g3+b3 e3 a3+c4 | e3 a#3+c#4 e3 b3+d4 | '
    'e3 c#4+e4 e3 d#4+f#4 | e3+e4+g4 e4+f#4+a4 e3+e4+g4 r |';
const _plumLowPizz = 'a#2:.5 e3+g3+c4 a2 d#3+f#3+c4 | '
    'g2 e3+g3+b3 f#2 f#3+a#3 | f#2 g#3+b3 f#2 a#3+c#4 | '
    'b2+f#3+b3 c3+f#3+a#3 b2+f#3+b3 r |';

/// Tiny steps on glass bells, and something heavier creeping below.
final sugarPlumFairy = Score(
  id: 'sugar_plum_fairy',
  meter: 2,
  room: 0.45,
  passages: const [
    Passage(
      bars: 4,
      bpm: 64,
      loud: 0.4,
      tune: Line(Voice.pizzicato,
          'g3+b3+e4:.5 r a3+c4+f#4 r | a#3+c#4+g4 r a3+c4+d#4 r |'),
      others: [Line(Voice.pizzicato, 'e2+e3:.5 r e2+e3 r |', volume: 0.7)],
    ),
    Passage(
      bars: 4,
      bpm: 65,
      loud: 0.48,
      tune: Line(Voice.celesta, _plum),
      others: [
        Line(Voice.pizzicato, _plumPizz, volume: 0.45),
        Line(Voice.reed, 'r:2 | r:2 | r:2 | r:1.5 e3:.125 d3 c3 b2 |',
            volume: 0.9),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 65,
      loud: 0.52,
      tune: Line(Voice.celesta, _plumLow),
      others: [
        Line(Voice.pizzicato, _plumLowPizz, volume: 0.5),
        Line(Voice.reed, 'a#2:.5 r:1.5 | r:2 | r:2 | r:1.5 b2:.125 a2 g2 f#2 |',
            volume: 0.9),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 66,
      loud: 0.56,
      tune: Line(Voice.celesta, _plum),
      others: [
        Line(Voice.celesta, _plum, shift: -12, volume: 0.4),
        Line(Voice.pizzicato, _plumPizz, volume: 0.5),
        Line(Voice.reed, 'e2:.5 r:1.5 | r:2 | r:2 | r:1.5 g4:.125 f#4 e4 d4 |',
            volume: 0.8),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 66,
      loud: 0.6,
      tune: Line(Voice.celesta, _plumTurn),
      others: [
        Line(
          Voice.strings,
          'c#4:.5 f#3+a#3+c#4 b3 r | b3 e3+g#3+b3 a3 r | '
          'a3 d3+f#3+a3 g3 r | g3 f#3+a3 e3+g3 b2 |',
          volume: 0.45,
          short: true,
        ),
        Line(
          Voice.reed,
          'r:1.5 f#4:.125 e4 d#4 c#4 | r:1.5 e4:.125 d4 c#4 b3 | '
          'r:1.5 d4:.125 c4 b3 a3 | g3:.5 r:1.5 |',
          volume: 0.8,
        ),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 66,
      loud: 0.62,
      loudTo: 0.72,
      tune: Line(
        Voice.strings,
        'r:.25 c#5:.5 d#5 e5 f#5 g5 e5 d#5:.75 | '
        'r:.25 c#5:.5 d#5 e5 f#5 g5 e5 d#5:.75 |',
      ),
      others: [
        Line(Voice.celesta, 'r:.25 c#6:.5 d#6 e6 f#6 g6 e6 d#6:.75 |',
            volume: 0.6),
        Line(
          Voice.pizzicato,
          'e3+c#4:.5 f#3+d#4 g3+e4 a3+f#4 | b3+g4 g3+e4 b2+f#3+d#4 r |',
          volume: 0.7,
        ),
      ],
    ),
    // A shower of sparks.
    Passage(
      bars: 2,
      bpm: 60,
      loud: 0.7,
      loudTo: 0.45,
      tune: Line(
        Voice.celesta,
        'b4:.0625 d#5 f#5 a5 b5 d#6 f#6 a6 b6 a6 f#6 d#6 b5 a5 f#5 d#5 '
        'c5 d5 f#5 a5 c6 d6 f#6 a6 c7 a6 f#6 d6 c6 a5 f#5 d5 | '
        'b4 d#5 f#5 a5 b5 d#6 f#6 a6 b6 a6 f#6 d#6 b5 a5 f#5 d#5 b6:1 |',
      ),
      others: [
        Line(Voice.harp, 'b2+f#3+b3+d#4:1 c3+f#3+a3+d4 | b2+f#3+b3+d#4:2 |'),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 65,
      loud: 0.55,
      tune: Line(Voice.celesta, _plum),
      others: [
        Line(
            Voice.strings,
            'e4+g4+b4:.125 e4 g4 b4 e4 g4 b4 e4 e4 a4 c5 e4 a4 c5 e4 a4 | '
            'e4 a#4 c#5 e4 a#4 c#5 e4 a#4 e4 g#4 d5 e4 g#4 d5 e4 g#4 | '
            'e4 a#4 g4 e4 a#4 g4 e4 a#4 d#4 a4 f#4 d#4 a4 f#4 d#4 a4 | '
            'e4 g4 b4 e4 f#4 a4 c5 f#4 e4:1 |',
            volume: 0.3),
        Line(Voice.pizzicato, _plumPizz, volume: 0.55),
        Line(Voice.reed, 'r:2 | r:2 | r:2 | r:1.5 e3:.125 d3 c3 b2 |',
            volume: 0.9),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 66,
      loud: 0.6,
      tune: Line(Voice.celesta, _plumTurn),
      others: [
        Line(
          Voice.pizzicato,
          'c#4:.5 f#3+a#3+c#4 b3 r | b3 e3+g#3+b3 a3 r | '
          'a3 d3+f#3+a3 g3 r | g3 f#3+a3 e3+g3 b2 |',
          volume: 0.6,
        ),
        Line(
          Voice.reed,
          'a#2:.5 r:1 f#4:.125 e4 d#4 c#4 | r:1.5 e4:.125 d4 c#4 b3 | '
          'r:1.5 d4:.125 c4 b3 a3 | g3:.5 r:1.5 |',
          volume: 0.8,
        ),
      ],
    ),
    Passage(
      bars: 3,
      bpm: 64,
      bpmTo: 56,
      loud: 0.45,
      tune: Line(
          Voice.celesta,
          'b5:.25 e6 g6 e6 b6:.5 r | e6:.25 g5 b5 e5 g5 e5 b4 e5 | '
          'e5+g5+b5+e6:.5 r:1.5 |'),
      others: [
        Line(Voice.pizzicato,
            'e3+b3:.5 r e3+g3 r | e3+b3 r e3+g3 r | e2+e3+b3:.5 r:1.5 |'),
      ],
    ),
  ],
);

// --- Russian Dance, Trepak (Tchaikovsky, The Nutcracker, 1892) ------------

const _trepakHead = 'g4:.5 g4:.25 f#4 g4:.5 g4 | e4 d4 c4 e4 | '
    'd4 d4:.25 c#4 d4:.5 d4 | b3 a3 g3 b3:.25 d4 |';
const _trepakA = '$_trepakHead '
    'a3:.5 a3:.25 d4 g3:.5 g3:.25 d4 | f#3:.5 f#3:.25 d4 a3:.5 a3:.25 d4 | '
    'b3:.5 b3:.25 d4 g3:.5 g3:.25 d4 | a3:.5 g3 a3:.25 d4 e4 f#4 | '
    '$_trepakHead '
    'a3:.5 a3:.25 d4 g3:.5 g3:.25 d4 | f#3:.5 f#3:.25 d4 a3:.5 a3:.25 d4 | '
    'b3:.5 b3:.25 d4 a3:.5 a3:.25 d4 |';
const _trepakBass =
    'g2:.5 d3 g2 d3 | c3 g3 c3 g3 | g2 d3 g2 d3 | g2 d3 g2 d3 | '
    'd3 a2 d3 a2 | d3 a2 d3 a2 | g2 d3 g2 d3 | d3 a2 d3 a2 | '
    'g2 d3 g2 d3 | c3 g3 c3 g3 | g2 d3 g2 d3 | g2 d3 g2 d3 | '
    'd3 a2 d3 a2 | d3 a2 d3 a2 | g2 d3 d3 a2 | g2:1 g2 |';
const _trepakChords = 'r:.25 b3+d4 r b3+d4 r b3+d4 r b3+d4 | '
    'r c4+e4 r c4+e4 r c4+e4 r c4+e4 | r b3+d4 r b3+d4 r b3+d4 r b3+d4 | '
    'r b3+d4 r b3+d4 r b3+d4 r b3+d4 | r a3+c4 r a3+c4 r a3+c4 r a3+c4 | '
    'r a3+c4 r a3+c4 r a3+c4 r a3+c4 | r b3+d4 r b3+d4 r b3+d4 r b3+d4 | '
    'r a3+c4 r a3+c4 r a3+c4 r a3+c4 |';
const _trepakB =
    'd4:.75 c#4:.25 d4:.5 c4 | b3:1 e3 | a3:.75 g#3:.25 a3:.5 g3 | '
    'f#3:1 b2 | e3:.5 e3:.25 d3 f#3:.5 f#3:.25 e3 | '
    'g3:.5 g3:.25 f#3 g#3:.5 g#3:.25 e3 | '
    'a3:.25 b3 c#4 d4 e4 d#4 e4 f4 | f#4:.5 f#4:.25 d4 a3:1 |';

/// Boots, jumps, and faster at every turn.
final russianDance = Score(
  id: 'russian_dance',
  meter: 2,
  passages: const [
    Passage(
      bars: 16,
      bpm: 150,
      loud: 0.75,
      tune: Line(Voice.strings, '$_trepakA g3:.5 e3 g3:.25 d4 e4 f#4 |',
          shift: 12, short: true),
      others: [
        Line(Voice.reed, '$_trepakA g3:.5 e3 g3 r |', volume: 0.6, short: true),
        Line(Voice.bass, _trepakBass),
        Line(Voice.strings, _trepakChords, volume: 0.4, short: true),
      ],
      drums: [
        Beat(Drum.tambourine, 'x...xx..', volume: 0.6),
        Beat(Drum.kick, 'x.x.', volume: 0.6),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 154,
      loud: 0.9,
      tune: Line(Voice.strings, '$_trepakA g3:.5 e3 g3:1 |',
          shift: 24, short: true),
      others: [
        Line(Voice.brass, '$_trepakA g3:.5 e3 g3:1 |', shift: 12, short: true),
        Line(Voice.bass, _trepakBass),
        Line(Voice.brass, _trepakChords, volume: 0.35, short: true),
      ],
      drums: [
        Beat(Drum.tambourine, 'xxxxxxxx', volume: 0.5),
        Beat(Drum.kick, 'X.X.', volume: 0.8),
        Beat(Drum.snare, '.x.x', volume: 0.6),
        Beat(Drum.cymbal, 'X...', bars: 4, volume: 0.7),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 154,
      loud: 0.7,
      tune: Line(Voice.brass, _trepakB),
      others: [
        Line(Voice.strings, _trepakB, shift: 12, volume: 0.6),
        Line(
          Voice.pizzicato,
          'd3:.5 a3+c4 d3 a3+c4 | g3 b3+d4 e3 g3+b3 | a2 e3+c4 a2 c#4+e4 | '
          'd3 a3+d4 b2 a3+d#4 | c3 g3+e4 d3 a3+c4 | e3 g3+b3 e3 b3+d4 | '
          'a2 a3+c#4 a2 g3+c#4 | d3 f#3+a3 d3 f#3+a3 |',
          volume: 0.8,
        ),
      ],
      drums: [Beat(Drum.tambourine, '..x...x.', volume: 0.5)],
    ),
    Passage(
      bars: 6,
      bpm: 156,
      bpmTo: 164,
      loud: 0.6,
      loudTo: 1,
      tune: Line(
        Voice.strings,
        'c5:.5 a4 c5 a4 | c5 a4 c5 a4 | c5:.25 a4 c5 a4 c5 a4 c5 a4 | '
        'c5 a4 c5 a4 c5 a4 c5 a4 | d5 c5 a4 f#4 d5 c5 a4 f#4 | '
        'd4:.5 r d5:.25 d5 e5 f#5 |',
      ),
      others: [
        Line(Voice.strings, 'd3+a3:.5 d3+a3 d3+a3 d3+a3 |', volume: 0.7),
        Line(Voice.timpani, 'd2:.5 d2 d2 d2 |', volume: 0.6),
      ],
      drums: [
        Beat(Drum.snare, 'x...x...x...x...x.x.x.x.x.x.x.x.xxxxxxxxx...xxxx',
            bars: 6, volume: 0.6),
      ],
    ),
    Passage(
      bars: 16,
      bpm: 164,
      bpmTo: 176,
      loud: 1,
      tune: Line(Voice.strings, '$_trepakA g3:.5 e3 g3:.25 d4 e4 f#4 |',
          shift: 24, short: true),
      others: [
        Line(Voice.flute, '$_trepakA g3:.5 e3 g3 r |',
            shift: 36, volume: 0.4, short: true),
        Line(Voice.brass, '$_trepakA g3:.5 e3 g3 r |', shift: 12, short: true),
        Line(Voice.bass, _trepakBass),
        Line(Voice.brass, _trepakChords, volume: 0.45, short: true),
      ],
      drums: [
        Beat(Drum.tambourine, 'xxxxxxxx', volume: 0.6),
        Beat(Drum.kick, 'X.X.'),
        Beat(Drum.snare, '.x.x', volume: 0.8),
        Beat(Drum.cymbal, 'X...', bars: 2, volume: 0.7),
      ],
    ),
    // As fast as they can.
    Passage(
      bars: 10,
      bpm: 180,
      bpmTo: 212,
      loud: 1,
      tune: Line(
        Voice.strings,
        'a5:.5 a5:.25 d6 c6:.5 c6:.25 d6 | b5:.5 b5:.25 d6 g5:.5 g5:.25 d6 | '
        'a5:.5 a5:.25 d6 c6:.5 c6:.25 d6 | b5:.5 b5:.25 d6 g5:.5 g5:.25 d6 | '
        'a5:.5 a5:.25 d6 g5:.5 g5:.25 d6 | a5:.5 a5:.25 d6 g5:.5 g5:.25 d6 | '
        'a5:.5 a5:.25 d6 g5:.5 g5:.25 d6 | a5:.5 d6 g5+b5+d6+g6:.5 r | '
        'g5+b5+d6+g6:.5 r g5+b5+d6+g6:.5 r | g5+b5+d6+g6:1 r |',
      ),
      others: [
        Line(
          Voice.brass,
          'a4:.5 a4:.25 d5 c5:.5 c5:.25 d5 | b4:.5 b4:.25 d5 g4:.5 g4:.25 d5 | '
          'a4:.5 a4:.25 d5 c5:.5 c5:.25 d5 | b4:.5 b4:.25 d5 g4:.5 g4:.25 d5 | '
          'a4:.5 a4:.25 d5 g4:.5 g4:.25 d5 | a4:.5 a4:.25 d5 g4:.5 g4:.25 d5 | '
          'a4:.5 a4:.25 d5 g4:.5 g4:.25 d5 | a4:.5 d5 g4+b4+d5:.5 r | '
          'g4+b4+d5:.5 r g4+b4+d5:.5 r | g4+b4+d5+g5:1 r |',
        ),
        Line(
          Voice.bass,
          'd3:1 d3 | g2 g2 | d3 d3 | g2 g2 | d3 g2 | d3 g2 | d3 g2 | '
          'd3 g2 | g2 g2 | g2 r |',
        ),
      ],
      drums: [
        Beat(Drum.kick, 'x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x...', bars: 10),
        Beat(Drum.snare, '.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x..........', bars: 10),
        Beat(Drum.cymbal, 'X...X...X...X.X.X.X.', bars: 10, volume: 0.8),
      ],
    ),
  ],
);

// --- Toccata in D minor (attributed to J. S. Bach, about 1705) ------------

const _toccataTurn = 'd5:1/6 e5 c#5 d5 e5 c#5 d5 e5 c#5 d5:.25 e5 '
    'f5:1/6 g5 e5 f5 g5 e5 f5 g5 e5 f5:.25 g5 | '
    'a5:1/6 bb5 g5 a5 bb5 g5 a5 bb5 g5 a5:2.25';
const _toccataFall = 'g5:1/6 bb5 e5 g5 bb5 e5 f5 a5 d5 f5 a5 d5 '
    'e5 g5 c5 e5 g5 c5 d5 f5 bb4 d5 f5 bb4 | '
    'c5 e5 a4 c5 e5 a4 bb4 d5 g4 bb4 d5 g4 '
    'a4 c5 f4 a4 c5 f4 g4 bb4 e4 g4 bb4 e4 | '
    'f4 a4 d4 f4 a4 d4 e4 g4 c#4 e4 g4 c#4';
const _toccataRun = 'd5:1.75 a4:.25 d5 e5 f5 d5 e5 f5 g5 e5 | '
    'f5 g5 a5 f5 g5 a5 bb5 g5 a5 f5 g5 e5 f5 d5 e5 c#5 | '
    'd5 a4 bb4 g4 a4 f4 g4 e4 f4 d4 g4 e4 f4 d4 e4 c#4 |';

/// An organ at midnight.
final toccata = Score(
  id: 'toccata',
  meter: 4,
  room: 0.9,
  passages: const [
    Passage(
      bars: 3,
      bpm: 50,
      loud: 0.85,
      tune: Line(
        Voice.organ,
        'a5:.125 g5 a5:1.25 r:.5 g5:.125 f5 e5 d5 c#5:.25 d5 r:1 | '
        'a4:.125 g4 a4:1.25 r:.5 e4:.25 f4 c#4 d4 r:1 | '
        'a3:.125 g3 a3:1.25 r:.5 g3:.125 f3 e3 d3 c#3:.25 d3:1 r:.25 |',
      ),
      others: [
        Line(
          Voice.organ,
          'a4:.125 g4 a4:1.25 r:.5 g4:.125 f4 e4 d4 c#4:.25 d4 r:1 | '
          'a3:.125 g3 a3:1.25 r:.5 e3:.25 f3 c#3 d3 r:1 | '
          'a2:.125 g2 a2:1.25 r:.5 g2:.125 f2 e2 d2 c#2:.25 d2:1 r:.25 |',
          volume: 0.8,
        ),
      ],
    ),
    // The chord piles up over the deepest pipe.
    Passage(
      bars: 2,
      bpm: 50,
      loud: 0.8,
      loudTo: 1,
      tune: Line(Voice.organ, 'r:.5 c#4 e4 g4 bb4 c#5 e5:1 | d5:4 |'),
      others: [
        Line(Voice.organ, 'd2+d3:8 |'),
        Line(Voice.organ, 'r:.5 c#4:3.5 | d4:1 a3:3 |', volume: 0.6),
        Line(Voice.organ, 'r:1 e4:3 | f#4:4 |', volume: 0.6),
        Line(Voice.organ, 'r:1.5 g4:2.5 | g4:1 f#4:3 |', volume: 0.6),
        Line(Voice.organ, 'r:2 bb4:2 | a4:4 |', volume: 0.6),
        Line(Voice.organ, 'r:2.5 c#5:1.5 | d5:4 |', volume: 0.6),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 80,
      loud: 0.62,
      tune: Line(Voice.organ, '$_toccataTurn r:.25 |'),
      others: [
        Line(Voice.organ, '$_toccataTurn r:.25 |', shift: -12, volume: 0.7),
      ],
    ),
    Passage(
      bars: 3,
      bpm: 84,
      loud: 0.75,
      tune: Line(Voice.organ, '$_toccataFall c#4+e4+g4+bb4:2 |', shift: 12),
      others: [
        Line(Voice.organ, '$_toccataFall c#4+e4+g4+bb4:2 |', volume: 0.7),
      ],
    ),
    Passage(
      bars: 1,
      bpm: 66,
      loud: 0.85,
      tune: Line(
        Voice.organ,
        'a5:.125 g5 f5 e5 d5 c#5 b4 c#5 a4:.25 c#5 e5 g5 '
        'f5:.125 g5 f5 g5 f5:.25 e5 d5:1 |',
      ),
      others: [Line(Voice.organ, 'r:1 a3+e4:1 a3+c#4 d3+a3 |', volume: 0.6)],
    ),
    Passage(
      bars: 3,
      bpm: 88,
      loud: 0.7,
      loudTo: 0.85,
      tune: Line(Voice.organ, _toccataRun, shift: 12),
      others: [
        Line(
          Voice.organ,
          'd4:2 a3:.25 a4 a3 a4 a3 a4 a3 a4 | '
          'a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 | '
          'a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 a3 a4 |',
          volume: 0.5,
        ),
      ],
    ),
    Passage(
      bars: 3,
      bpm: 56,
      loud: 0.95,
      loudTo: 1,
      tune: Line(Voice.organ,
          'd5:1 g5+bb5 f5+a5 e5+g5 | c#5+e5+a5:2 d5+f5+a5:1 c#5+e5 | d5:4 |'),
      others: [
        Line(
          Voice.organ,
          'f4+a4:1 bb4+d5 a4+d5 g4+bb4 | a4:2 a4:1 g4+a4 | f4+a4:4 |',
          volume: 0.8,
        ),
        Line(Voice.organ, 'd3:1 g2 d3 g2 | a2+a3:2 a2+a3 | d2+d3:4 |'),
      ],
    ),
  ],
);

// --- Happy Birthday (Patty and Mildred Hill, 1893) ------------------------

const _birthday = 'r:2 d4:.75 d4:.25 | e4:1 d4 g4 | f#4:2 d4:.75 d4:.25 | '
    'e4:1 d4 a4 | g4:2 d4:.75 d4:.25 | d5:1 b4 g4 | f#4 e4 c5:.75 c5:.25 | '
    'b4:1 g4 a4 |';
const _birthdayBass = 'r:3 | g2:3 | d3 | d3 | g2 | g2 | c3 | d3 |';
const _birthdayChords = 'r:3 | r:1 b3+d4 b3+d4 | r a3+c4 a3+c4 | '
    'r a3+c4 a3+c4 | r b3+d4 b3+d4 | r b3+d4 b3+d4 | r c4+e4 c4+e4 | '
    'r b3+d4 a3+c4 |';
const _birthdayUnder = 'r:3 | c4:1 b3 b3 | c4:3 | c4:1 c4 c4 | b3:3 | '
    'g4:1 g4 d4 | c4 c4 e4 | d4 d4 c4 |';

/// One candle after another, then the cake, then everybody.
final happyBirthday = Score(
  id: 'happy_birthday',
  meter: 3,
  passages: const [
    Passage(
      bars: 8,
      bpm: 96,
      loud: 0.42,
      tune: Line(Voice.celesta, _birthday, shift: 12),
      others: [
        Line(Voice.harp, _birthdayBass, volume: 0.6),
        Line(Voice.harp, _birthdayChords, volume: 0.4),
      ],
    ),
    // A held breath while the key goes up.
    Passage(
      bars: 2,
      bpm: 96,
      bpmTo: 104,
      loud: 0.45,
      loudTo: 0.7,
      tune: Line(Voice.celesta, 'g5:1 b5 d6 | e6 c#6 g5 |'),
      others: [
        Line(Voice.strings, 'g2+b3+d4+g4:3 | a2+c#4+e4+g4 |', volume: 0.7),
      ],
      drums: [Beat(Drum.cymbal, '...o..', bars: 2, volume: 0.4)],
    ),
    Passage(
      bars: 8,
      bpm: 112,
      loud: 0.72,
      tune: Line(Voice.brass, _birthday, shift: 7),
      others: [
        Line(Voice.strings, _birthday, shift: 19, volume: 0.6),
        Line(Voice.strings, _birthdayUnder, shift: 7, volume: 0.5),
        Line(Voice.bass, _birthdayBass, shift: 7),
        Line(Voice.pizzicato, _birthdayChords, shift: 7, volume: 0.6),
      ],
      drums: [
        Beat(Drum.kick, 'x..', volume: 0.5),
        Beat(Drum.tambourine, '.xx', volume: 0.5),
      ],
    ),
    Passage(
      bars: 1,
      bpm: 112,
      loud: 0.8,
      tune: Line(Voice.brass, 'd5:1 e5 f#5 |'),
      others: [
        Line(Voice.strings, 'd4+f#4+a4:1 e4+g4+a4 f#4+a4+d5 |', volume: 0.7),
        Line(Voice.bass, 'd3:1 c#3 d3 |'),
      ],
      drums: [Beat(Drum.snare, 'x.xxxx', volume: 0.5)],
    ),
    Passage(
      bars: 8,
      bpm: 126,
      loud: 0.95,
      loudTo: 1,
      tune: Line(Voice.brass, _birthday, shift: 12),
      others: [
        Line(Voice.strings, _birthday, shift: 24, volume: 0.7),
        Line(Voice.choir, _birthdayUnder, shift: 12, volume: 0.7),
        Line(Voice.celesta, _birthday, shift: 24, volume: 0.6),
        Line(Voice.bass, _birthdayBass),
        Line(Voice.strings, _birthdayChords, volume: 0.6, short: true),
      ],
      drums: [
        Beat(Drum.kick, 'X..', volume: 0.8),
        Beat(Drum.clap, '.xx', volume: 0.8),
        Beat(Drum.cymbal, '..X.........', bars: 4, volume: 0.7),
      ],
    ),
    Passage(
      bars: 4,
      bpm: 126,
      loud: 1,
      tune: Line(
        Voice.brass,
        'g5:1 d5:.5 d5 e5:1 | d5 r f#5 | g5+b5+d6:1 r g5+b5+d6 | '
        'b5+d6+g6:3 |',
      ),
      others: [
        Line(
          Voice.strings,
          'b4+d5+g5:1 d4:.5 d4 e4:1 | d4 r a4+c5+f#5 | '
          'b4+d5+g5:1 r b4+d5+g5 | g4+b4+d5+g5:3 |',
          volume: 0.9,
        ),
        Line(Voice.bass, 'g2:1 d3 d3 | d3 r d3 | g2 r g2 | g2:3 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X.......X.X.X...........', bars: 4),
        Beat(Drum.kick, 'X.x.x.x...x.X...X.X.....', bars: 4),
        Beat(Drum.snare, 'x.xxx.x...xxx...x.x.....', bars: 4),
      ],
    ),
  ],
);

// --- Canon in D (Johann Pachelbel, about 1690) ----------------------------

const _canonGround = 'd3:1 a2 b2 f#2 | g2 d2 g2 a2 |';
const _canonHarp = 'd3:.5 f#3 a3 d4 a2 e3 a3 c#4 | '
    'g2 b2 d3 g3 g2 b2 d3 g3 |';

/// Each verse of the tune: the others follow with the one before.
const _canonVerses = [
  'f#5:1 e5 d5 c#5 | b4 a4 b4 c#5 |',
  'd5:1 c#5 b4 a4 | g4 f#4 g4 e4 |',
  'd4:.5 f#4 a4 g4 f#4 d4 f#4 e4 | d4 b3 d4 a4 g4 b4 a4 g4 |',
  'f#4:.5 d4 e4 c#5 d5 f#5 a5 a4 | b4 g4 a4 f#4 d4 d5 d5:.75 c#5:.25 |',
  'd5:.25 c#5 d5 d4 c#4 a4 e4 f#4 d4 d5 c#5 b4 c#5 f#5 a5 b5 | '
      'g5 f#5 e5 g5 f#5 e5 d5 c#5 b4 a4 g4 f#4 e4 g4 f#4 e4 |',
  'f#5:1.5 g5:.25 f#5 e5:1.5 f#5:.25 e5 | '
      'd5:1.5 e5:.25 d5 d5:.5 g5 e5 a5 |',
  'a5:.25 f#5:.125 g5 a5:.25 f#5:.125 g5 a5 a4 b4 c#5 d5 e5 f#5 g5 '
      'f#5:.25 d5:.125 e5 f#5:.25 f#4:.125 g4 a4 b4 a4 g4 a4 f#4 g4 a4 | '
      'g4:.25 b4:.125 a4 g4:.25 f#4:.125 e4 f#4 e4 d4 e4 f#4 g4 a4 b4 '
      'g4:.25 b4:.125 a4 b4:.25 c#5:.125 d5 a4 b4 c#5 d5 e5 f#5 g5 a5 |',
  'f#5:.25 d5:.125 e5 f#5:.25 e5:.125 d5 e5 c#5 d5 e5 f#5 e5 d5 c#5 '
      'd5:.25 b4:.125 c#5 d5:.25 d4:.125 e4 f#4 g4 f#4 e4 f#4 d5 c#5 d5 | '
      'b4:.25 d5:.125 c#5 b4:.25 a4:.125 g4 a4 g4 f#4 g4 a4 b4 c#5 d5 '
      'b4:.25 d5:.125 c#5 d5:.25 c#5:.125 b4 c#5 d5 e5 d5 c#5 d5 b4 c#5 |',
];

/// One melody chasing itself, the second and third voice a verse behind.
final canonInD = Score(
  id: 'canon_in_d',
  meter: 4,
  room: 0.45,
  passages: [
    const Passage(
      bars: 2,
      bpm: 60,
      loud: 0.4,
      tune: Line(Voice.harp, _canonGround),
      others: [Line(Voice.strings, _canonGround, volume: 0.5)],
    ),
    for (final (i, verse) in _canonVerses.indexed)
      Passage(
        bars: 2,
        bpm: 61.0 + i,
        loud: 0.45 + 0.055 * i,
        loudTo: 0.5 + 0.055 * i,
        tune: Line(Voice.strings, verse),
        others: [
          if (i >= 1)
            Line(Voice.strings, _canonVerses[i - 1],
                volume: 0.55, shift: i < 3 ? 0 : -12),
          if (i >= 2)
            Line(Voice.reed, _canonVerses[i - 2], volume: 0.35, shift: -12),
          if (i >= 6) Line(Voice.flute, verse, shift: 12, volume: 0.35),
          const Line(Voice.strings, _canonGround, volume: 0.8),
          const Line(Voice.harp, _canonHarp, volume: 0.5),
        ],
      ),
    // All together, the first verse again.
    const Passage(
      bars: 2,
      bpm: 64,
      loud: 0.95,
      loudTo: 1,
      tune: Line(Voice.strings, 'f#6:1 e6 d6 c#6 | b5 a5 b5 c#6 |'),
      others: [
        Line(Voice.strings, 'd6:1 c#6 b5 a5 | g5 f#5 g5 e5 |', volume: 0.6),
        Line(Voice.flute,
            'd5:.5 f#5 a5 g5 f#5 d5 f#5 e5 | d5 b4 d5 a5 g5 b5 a5 g5 |',
            volume: 0.5),
        Line(
            Voice.choir,
            'f#4+a4+d5:1 e4+a4+c#5 d4+f#4+b4 c#4+f#4+a4 | '
            'd4+g4+b4 d4+f#4+a4 d4+g4+b4 e4+a4+c#5 |',
            volume: 0.6),
        Line(Voice.strings, _canonGround),
        Line(Voice.harp, _canonHarp, volume: 0.6),
      ],
    ),
    const Passage(
      bars: 2,
      bpm: 60,
      bpmTo: 48,
      loud: 0.85,
      loudTo: 0.4,
      tune: Line(Voice.strings, 'd6:2 c#6:1 b5:.5 c#6 | d6:4 |'),
      others: [
        Line(Voice.strings, 'f#5:2 e5:1 d5:.5 e5 | f#4+a4+f#5:4 |',
            volume: 0.6),
        Line(Voice.strings, 'd3:1 a2 g2 a2 | d2+d3:4 |', volume: 0.9),
        Line(Voice.harp,
            'd3:.5 f#3 a3 d4 g3 b3 a3 c#4 | d3:.25 f#3 a3 d4 f#4 a4 d5:2.5 |',
            volume: 0.6),
      ],
    ),
  ],
);

// --- Gymnopedie No. 1 (Erik Satie, 1888) ----------------------------------

const _gymno = 'r:1 f#5 a5 | g5 f#5 c#5 | b4 c#5 d5 | a4:3 |';
const _gymnoBass = 'g2:3 | d2 |';
const _gymnoChords = 'r:1 b3+d4+f#4:2 | r:1 a3+c#4+f#4:2 |';

/// One slow light at a time.
final gymnopedie = Score(
  id: 'gymnopedie',
  meter: 3,
  room: 0.5,
  passages: const [
    Passage(
      bars: 4,
      bpm: 74,
      loud: 0.35,
      tune: Line(Voice.piano, _gymnoBass),
      others: [Line(Voice.piano, _gymnoChords, volume: 0.6)],
    ),
    Passage(
      bars: 8,
      bpm: 74,
      loud: 0.5,
      tune: Line(Voice.piano, '$_gymno f#4:12 |'),
      others: [
        Line(Voice.piano, _gymnoBass, volume: 0.7),
        Line(Voice.piano, _gymnoChords, volume: 0.45),
      ],
    ),
    Passage(
      bars: 9,
      bpm: 74,
      loud: 0.55,
      tune: Line(Voice.piano, '$_gymno c#5:3 | f#5 | e4:9 |'),
      others: [
        Line(Voice.strings, 'r:12 c#5:3 | f#5 | e4:9 |', volume: 0.35),
        Line(Voice.piano, 'g2:3 | d2 | g2 | d2 | f#2 | b1 | e2 | e2 | d2 |',
            volume: 0.7),
        Line(
          Voice.piano,
          'r:1 b3+d4+f#4:2 | r:1 a3+c#4+f#4:2 | r:1 b3+d4+f#4:2 | '
          'r:1 a3+c#4+f#4:2 | r:1 a3+c#4+f#4:2 | r:1 b3+d4+f#4:2 | '
          'r:1 g3+b3:2 | r:1 b3+d4+g4:2 | r:1 f3+a3+d4:2 |',
          volume: 0.45,
        ),
      ],
    ),
    Passage(
      bars: 10,
      bpm: 76,
      loud: 0.62,
      tune: Line(
        Voice.piano,
        'a4:1 b4 c5 | e5 d5 b4 | d5 c5 b4 | d5:5 d5:1 | e5 f5 g5 | '
        'a5 c5 d5 | e5 d5 b4 | d5:5 d5:1 |',
      ),
      others: [
        Line(
          Voice.strings,
          'a4:1 b4 c5 | e5 d5 b4 | d5 c5 b4 | d5:5 d5:1 | e5 f5 g5 | '
          'a5 c5 d5 | e5 d5 b4 | d5:5 r:1 |',
          volume: 0.35,
        ),
        Line(Voice.piano, 'a2:3 | d2 | d2 | d2 | d2 | d2 | d2 | d2 | d2 | d2 |',
            volume: 0.7),
        Line(
          Voice.piano,
          'r:1 a3+c4+e4:2 | r:1 g3+b3+e4:2 | r:1 g3+b3+e4:2 | '
          'r:1 e3+a3+d4:2 | r:1 f#3+a3+d4:2 | r:1 a3+c4+f4:2 | '
          'r:1 a3+c4+e4:2 | r:1 g3+b3+e4:2 | r:1 e3+a3+d4:2 | '
          'r:1 f#3+a3+d4:2 |',
          volume: 0.45,
        ),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 74,
      bpmTo: 62,
      loud: 0.58,
      loudTo: 0.38,
      tune: Line(
        Voice.piano,
        'g5:3 | f#5 | b4:1 a4 b4 | c#5 d5 e5 | c#5 d5 e5 | f#4:3 | '
        'c4+e4+a4+c5 | d4+f#4+a4+d5 |',
      ),
      others: [
        Line(Voice.strings, 'g5:3 | f#5 | r | r | r | f#4 | c5 | d5 |',
            volume: 0.35),
        Line(Voice.piano, 'e2:3 | f#2 | b1 | e2 | e2 | a1 | a1+a2 | d2 |',
            volume: 0.7),
        Line(
          Voice.piano,
          'r:1 b3+e4+g4:2 | r:1 a3+c#4+f#4:2 | r:1 b3+d4+f#4:2 | '
          'r:1 c#4+e4+a4:2 | r:1 a3+c#4+a4:2 | r:1 a3+d4:1 b3+d4+g4 | '
          'r:3 | r:3 |',
          volume: 0.45,
        ),
      ],
    ),
  ],
);

// --- Flight of the Bumblebee (Nikolai Rimsky-Korsakov, 1900) --------------

const _bee = 'e5:.25 d#5 d5 c#5 c5 f5 e5 d#5 | e5 d#5 d5 c#5 c5 c#5 d5 d#5 | '
    'e5 d#5 d5 c#5 c5 f5 e5 d#5 | e5 d#5 d5 c#5 c5 c#5 d5 d#5 | '
    'e5 d#5 d5 c#5 d5 c#5 c5 b4 | c5 c#5 d5 d#5 e5 f5 e5 d#5 | '
    'e5 d#5 d5 c#5 d5 c#5 c5 b4 | c5 c#5 d5 d#5 e5';
const _beeWait = 'a5:.25 a#5:.125 a#5 a#5 a#5 a#5 a#5 a#5 '
    'a#5 a#5 a#5 a#5 a#5 a#5 a#5 |';
const _beeHum = 'a4:.25 a#4 a4 g#4 a4 a#4 a4 g#4 | '
    'a4 a#4 a4 g#4 a4 a#4 a4 g#4 | a4 a#4 b4 c5 c#5 c5 b4 a#4 | '
    'a4 a#4 b4 c5 c#5 c5 b4 a#4 |';

/// One light, very busy.
final bumblebee = Score(
  id: 'bumblebee',
  meter: 2,
  passages: const [
    Passage(
      bars: 4,
      bpm: 150,
      loud: 0.7,
      loudTo: 0.5,
      tune: Line(
        Voice.flute,
        'e6:.25 d#6 d6 c#6 d6 c#6 c6 b5 | c6 b5 a#5 a5 g#5 g5 f#5 f5 | '
        'e5 d#5 d5 c#5 d5 c#5 c5 b4 | c5 b4 a#4 a4 g#4 g4 f#4 f4 |',
      ),
      others: [
        Line(
            Voice.strings,
            'e3+g#3+b3+d4:.5 r:1.5 | r:2 | '
            'e3+g#3+b3+d4:.5 r:1.5 | r:2 |',
            volume: 0.6),
      ],
    ),
    Passage(
      bars: 2,
      bpm: 156,
      loud: 0.45,
      tune: Line(Voice.pizzicato,
          'e4:.5 a3+c4+e4 a3+c4+e4 a3+c4+e4 | e4 a3+c4+e4 a3+c4+e4 r |'),
      others: [Line(Voice.bass, 'a2:1 e2 |', volume: 0.7)],
    ),
    Passage(
      bars: 8,
      bpm: 160,
      loud: 0.5,
      tune: Line(Voice.flute, '$_bee f#5 g5 g#5 |'),
      others: [
        Line(
            Voice.pizzicato,
            'a2:.5 c4+e4 e3 c4+e4 | a2 c4+e4 e3 c4+e4 | '
            'a2 c4+e4 e3 c4+e4 | a2 c4+e4 e3 c4+e4 | '
            'e3 b3+e4 e2 b3+d4 | a2 c4+e4 e3 c4+e4 | '
            'e3 b3+e4 e2 b3+d4 | a2 c4+e4 e3 c4+e4 |',
            volume: 0.6),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 160,
      loud: 0.6,
      tune: Line(Voice.flute, '$_bee f5 e5 d#5 |', shift: 5),
      others: [
        Line(Voice.strings, '$_bee f5 e5 d#5 |', shift: -7, volume: 0.35),
        Line(
            Voice.pizzicato,
            'd3:.5 f4+a4 a2 f4+a4 | d3 f4+a4 a2 f4+a4 | '
            'd3 f4+a4 a2 f4+a4 | d3 f4+a4 a2 f4+a4 | '
            'a2 e4+a4 a2 e4+g4 | d3 f4+a4 a2 f4+a4 | '
            'a2 e4+a4 a2 e4+g4 | d3 f4+a4 a2 f4+a4 |',
            volume: 0.6),
      ],
    ),
    // It stops, turns, and comes back.
    Passage(
      bars: 8,
      bpm: 162,
      loud: 0.68,
      tune: Line(
          Voice.strings,
          'a5:.25 r:1.75 | $_beeWait '
          'a5:.25 r:1.75 | r:.25 a#4:.125 a#4 a#4 a#4 a#4 a#4 a#4 '
          'a#4 a#4 a#4 a#4 a#4 a#4 a#4 | $_beeHum'),
      others: [
        Line(
            Voice.pizzicato,
            'a3+d4+f4:.5 a3+d4+f4 a3+d4+f4 a3+d4+f4 | '
            'a#3+d4+g4 r:1.5 | a3+d4+f4:.5 a3+d4+f4 a3+d4+f4 a3+d4+f4 | '
            'a#2+d3+g3 r:1.5 | a2:.5 r a3+c#4+e4 r | a2 r a3+c#4+e4 r | '
            'a2 r a3+c#4+e4 r | a2 r a3+c#4+e4 r |',
            volume: 0.7),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 164,
      loud: 0.75,
      tune: Line(
          Voice.flute,
          'a5:.25 r:1.75 | $_beeWait '
          'a5:.25 r:1.75 | r:.25 a#4:.125 a#4 a#4 a#4 a#4 a#4 a#4 '
          'a#4 a#4 a#4 a#4 a#4 a#4 a#4 | $_beeHum',
          shift: 5),
      others: [
        Line(
            Voice.pizzicato,
            'd4+g4+b4:.5 d4+g4+b4 d4+g4+b4 d4+g4+b4 | '
            'd#4+g4+c5 r:1.5 | d4+g4+b4:.5 d4+g4+b4 d4+g4+b4 d4+g4+b4 | '
            'd#3+g3+c4 r:1.5 | d3:.5 r d4+f#4+a4 r | d3 r d4+f#4+a4 r | '
            'd3 r d4+f#4+a4 r | d3 r d4+f#4+a4 r |',
            volume: 0.7),
      ],
    ),
    Passage(
      bars: 10,
      bpm: 166,
      loud: 0.8,
      loudTo: 0.6,
      tune: Line(
        Voice.strings,
        'd5:.25 c#5 c5 b4 a#4 d#5 d5 c#5 | d5 c#5 c5 b4 a#4 b4 c5 c#5 | '
        'd5 c#5 c5 b4 c5 b4 a#4 a4 | a#4 b4 c5 c#5 c5 c#5 d5 d#5 | '
        'e5 d#5 d5 c#5 d5 c#5 c5 b4 | c5 b4 a#4 a4 g#4 g4 f#4 f4 | '
        'e4 f4 e4 d#4 e4 f4 e4 d#4 | e4 f4 e4 d#4 e4 f4 e4 d#4 | '
        'e4 f4 f#4 g4 g#4 a4 a#4 b4 | c5 c#5 d5 d#5 e5 f5 f#5 g5 |',
      ),
      others: [
        Line(
            Voice.pizzicato,
            'g2:.5 a#3+d4 d3 a#3+d4 | g2 a#3+d4 d3 a#3+d4 | '
            'd3 a3+d4 d3 f#3+c4 | g2 a#3+d4 a2 c4+e4 | '
            'e3 g#3+d4 e3 g#3+d4 | e3 g#3+d4 e3 r | '
            'e3 r e2 r | e3 r e2 r | e3 g#3+d4 r g#3+d4 | '
            'e3 g#3+d4 r g#3+d4 |',
            volume: 0.7),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 170,
      loud: 0.85,
      loudTo: 0.95,
      tune: Line(Voice.flute, '$_bee f#5 g5 g#5 |', shift: 12),
      others: [
        Line(Voice.strings, '$_bee f#5 g5 g#5 |', volume: 0.7),
        Line(
            Voice.strings,
            'a2:.5 c4+e4 e3 c4+e4 | a2 c4+e4 e3 c4+e4 | '
            'a2 c4+e4 e3 c4+e4 | a2 c4+e4 e3 c4+e4 | '
            'e3 b3+e4 e2 b3+d4 | a2 c4+e4 e3 c4+e4 | '
            'e3 b3+e4 e2 b3+d4 | a2 c4+e4 e3 c4+e4 |',
            volume: 0.6,
            short: true),
      ],
      drums: [Beat(Drum.tambourine, '.x.x', volume: 0.35)],
    ),
    // Up, up, and out of the window.
    Passage(
      bars: 5,
      bpm: 172,
      loud: 0.9,
      tune: Line(
        Voice.flute,
        'a5:.25 g#5 g5 f#5 f5 f#5 g5 g#5 | a5 g#5 g5 g#5 a5 a#5 b5 c6 | '
        'c#6 d6 d#6 e6 f6 f#6 g6 g#6 | a6:.5 r:1 e4+a4+c5:.5 | '
        'c5+e5+a5:.5 r:1.5 |',
      ),
      others: [
        Line(
            Voice.strings,
            'f3+a3+d4:.5 r:1.5 | e3+a3+c4:.5 r:1.5 | e3+g#3+d4:.5 r:1.5 | '
            'a3+c4+e4:.5 r:1 e2+e3:.5 | a2+a3+c4:.5 r:1.5 |',
            volume: 0.8),
      ],
      drums: [Beat(Drum.cymbal, '........X.', bars: 5, volume: 0.6)],
    ),
  ],
);

// --- Neon: our own --------------------------------------------------------

const _neonPad = 'a3+c4+e4:4 | f3+a3+c4 | g3+c4+e4 | g3+b3+d4 |';
const _neonBass = 'r:.5 a2 r a2 r a2 r a2 | r f2 r f2 r f2 r f2 | '
    'r c3 r c3 r c3 r c3 | r g2 r g2 r g2 r b2 |';
const _neonArp = 'a4:.5 c5 e5 a5 e5 c5 e5 c5 | f4 a4 c5 f5 c5 a4 c5 a4 | '
    'g4 c5 e5 g5 e5 c5 e5 c5 | g4 b4 d5 g5 d5 b4 d5 b4 |';
const _neonHook = 'e5:.75 e5 c5:.5 d5:.75 e5 a4:.5 | '
    'c5:.75 c5 a4:.5 c5:.75 d5 c5:.5 | e5:.75 e5 g5:.5 e5:.75 d5 c5:.5 | '
    'd5:.75 d5 b4:.5 d5:1 g5 |';
const _neonHook2 = 'e5:.75 e5 c5:.5 d5:.75 e5 a5:.5 | '
    'a5:.75 g5 f5:.5 e5:.75 d5 c5:.5 | e5:.75 g5 e5:.5 d5:.75 c5 d5:.5 | '
    'b4:.75 c5 d5:.5 b4:1 r:1 |';

/// A night at the club: it builds, and it drops.
final neon = Score(
  id: 'neon',
  meter: 4,
  room: 0.2,
  passages: const [
    Passage(
      bars: 4,
      bpm: 124,
      loud: 0.5,
      loudTo: 0.6,
      tune: Line(Voice.synth, _neonArp, short: true),
      others: [Line(Voice.strings, _neonPad, volume: 0.5)],
      drums: [Beat(Drum.hat, '..x...x...x...x.', volume: 0.5)],
    ),
    Passage(
      bars: 8,
      bpm: 124,
      loud: 0.7,
      tune: Line(Voice.piano, _neonHook),
      others: [
        Line(Voice.synthBass, _neonBass, volume: 0.8),
        Line(Voice.strings, _neonPad, volume: 0.45),
        Line(Voice.synth, _neonArp, volume: 0.3, short: true),
      ],
      drums: [
        Beat(Drum.kick, 'X...X...X...X...'),
        Beat(Drum.hat, '..x...x...x...x.', volume: 0.7),
        Beat(Drum.clap, '....x.......x...', volume: 0.6),
      ],
    ),
    // Holding back.
    Passage(
      bars: 4,
      bpm: 124,
      loud: 0.5,
      loudTo: 0.9,
      tune: Line(
        Voice.synth,
        'e5:1 e5 e5 e5 | e5:.5 e5 e5 e5 e5 e5 e5 e5 | '
        'g5:.25 g5 g5 g5 g5 g5 g5 g5 g5 g5 g5 g5 g5 g5 g5 g5 | '
        'b5 b5 b5 b5 b5 b5 b5 b5 b5:.5 r:1.5 |',
        short: true,
      ),
      others: [
        Line(Voice.strings, 'a3+c4+e4:4 | f3+a3+c4 | g3+b3+d4:7 r:1 |',
            volume: 0.7),
      ],
      drums: [
        Beat(
          Drum.snare,
          'x...x...x...x... x.x.x.x.x.x.x.x. xxxxxxxxxxxxxxxx xxxxxxxxx.......',
          bars: 4,
          volume: 0.5,
        ),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 124,
      loud: 1,
      tune: Line(Voice.synth, '$_neonHook $_neonHook2'),
      others: [
        Line(Voice.brass, '$_neonHook $_neonHook2',
            shift: -12, volume: 0.4, short: true),
        Line(Voice.synthBass, _neonBass),
        Line(Voice.strings, _neonPad, volume: 0.5),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...............', bars: 4, volume: 0.8),
        Beat(Drum.kick, 'X...X...X...X...'),
        Beat(Drum.clap, '....X.......X...', volume: 0.9),
        Beat(Drum.hat, '..X...X...X...X.', volume: 0.8),
        Beat(Drum.tambourine, 'x.xxx.xxx.xxx.xx', volume: 0.3),
      ],
    ),
    // Everyone breathes.
    Passage(
      bars: 4,
      bpm: 124,
      loud: 0.5,
      loudTo: 0.75,
      tune: Line(Voice.piano, 'a4:2 c5 | c5:3 a4:1 | g4:2 e5 | d5:3 g5:1 |'),
      others: [
        Line(Voice.strings, _neonPad, volume: 0.7),
        Line(Voice.synth, _neonArp, volume: 0.3, short: true),
      ],
      drums: [
        Beat(Drum.snare, '$_rest16$_rest16 x...x...x...x... x.x.x.x.xxxx....',
            bars: 4, volume: 0.4),
      ],
    ),
    Passage(
      bars: 8,
      bpm: 126,
      loud: 1,
      tune: Line(Voice.synth, '$_neonHook $_neonHook2'),
      others: [
        Line(Voice.synth, '$_neonHook $_neonHook2', shift: 12, volume: 0.4),
        Line(Voice.brass, '$_neonHook $_neonHook2',
            shift: -12, volume: 0.5, short: true),
        Line(Voice.synthBass, _neonBass),
        Line(Voice.strings, _neonPad, volume: 0.5),
        Line(
            Voice.piano,
            'a3+c4+e4:.75 a3+c4+e4 a3+c4+e4:2.5 | '
            'f3+a3+c4:.75 f3+a3+c4 f3+a3+c4:2.5 | '
            'g3+c4+e4:.75 g3+c4+e4 g3+c4+e4:2.5 | '
            'g3+b3+d4:.75 g3+b3+d4 g3+b3+d4:2.5 |',
            volume: 0.6),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...............', bars: 4, volume: 0.9),
        Beat(Drum.kick, 'X...X...X...X...'),
        Beat(Drum.clap, '....X.......X..x', volume: 0.9),
        Beat(Drum.hat, '..X...X...X...X.', volume: 0.8),
        Beat(Drum.tambourine, 'x.xxx.xxx.xxx.xx', volume: 0.4),
      ],
    ),
    Passage(
      bars: 1,
      bpm: 126,
      loud: 1,
      tune: Line(Voice.synth, 'a4+c5+e5+a5:4 |'),
      others: [
        Line(Voice.strings, 'a3+c4+e4+a4:4 |', volume: 0.7),
        Line(Voice.synthBass, 'a1+a2:4 |'),
      ],
      drums: [
        Beat(Drum.cymbal, 'X...'),
        Beat(Drum.kick, 'X...'),
      ],
    ),
  ],
);

const _rest16 = '................';

/// The music of every light show.
final showScores = <Score>[
  mountainKing,
  canCan,
  williamTell,
  spring,
  odeToJoyShow,
  blueDanube,
  bumblebee,
  toccata,
  canonInD,
  gymnopedie,
  happyBirthday,
  neon,
  radetzkyMarch,
  carolOfTheBells,
  sugarPlumFairy,
  russianDance,
];
