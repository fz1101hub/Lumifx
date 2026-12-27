import 'package:lumifx/src/core/sound/melody.dart';
import 'package:lumifx/src/core/sound/sound_player.dart';
import 'package:lumifx/src/core/sound/soundscape.dart';
import 'package:lumifx/src/core/sound/tune.dart';

class FakeSoundPlayer implements SoundPlayer {
  final calls = <String>[];
  Soundscape? playing;
  double? volume;

  /// Where the tune was to begin.
  Duration from = Duration.zero;

  /// How many times the cues on top were stopped.
  int cueStops = 0;

  @override
  Future<void> play(Soundscape soundscape,
      {required double volume, Duration from = Duration.zero}) async {
    playing = soundscape;
    this.from = from;
    this.volume = volume;
    calls.add('play ${soundscape.ambiences.map((a) => a.name).join('+')}');
    await starting;
  }

  /// Completes when the sound is made and plays; at once when null.
  Future<void>? starting;

  /// Where the tune is, as the phone would say.
  Duration? Function() tuneAt = () => null;

  @override
  Future<Duration?> melodyPosition() async => tuneAt();

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> stop() async {
    playing = null;
    calls.add('stop');
  }

  @override
  Future<void> setVolume(double volume) async => this.volume = volume;

  @override
  Future<void> stopCues() async => cueStops++;

  /// What was got ready ahead.
  final prepared = <String>[];

  @override
  Future<void> prepare({
    Iterable<int> midis = const [],
    Instrument instrument = Instrument.musicBox,
    bool thunder = false,
    Tune? tune,
  }) async =>
      prepared.addAll([
        for (final m in midis) 'note $m',
        if (thunder) 'thunder',
        if (tune != null) 'tune ${tune.id}',
      ]);

  @override
  Future<void> thunder({required double volume}) async => calls.add('thunder');

  @override
  Future<void> note(int midi, Instrument instrument,
          {required double volume}) async =>
      calls.add('note $midi');
}
