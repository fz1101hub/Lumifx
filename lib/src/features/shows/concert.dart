import '../../core/effects/effect.dart';
import '../../core/sound/show_music.dart';
import '../home/seasons.dart';
import 'show_catalog.dart';

/// The programme of the concert: loud and quiet by turns, the great chorus
/// last. The Christmas pieces only around Christmas, and Happy Birthday
/// never: it waits for its day.
List<LightingEffect> concertShows(DateTime now) {
  final season = seasonOf(now);
  final christmas = season == Season.christmas || season == Season.newYear;
  return [
    for (final score in [
      mountainKing,
      gymnopedie,
      canCan,
      spring,
      if (christmas) sugarPlumFairy,
      bumblebee,
      blueDanube,
      if (christmas) russianDance,
      toccata,
      canonInD,
      if (christmas) carolOfTheBells,
      neon,
      williamTell,
      radetzkyMarch,
      odeToJoyShow,
    ])
      builtinShows.firstWhere((show) => show.id == 'show_${score.id}'),
  ];
}
