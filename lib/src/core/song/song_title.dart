import '../text_fold.dart';
import 'song.dart';

/// What is said in brackets or after a dash about the recording, not the
/// song: "(Official Video)", "- Remastered 2011", "[feat. Someone]".
final _aside = RegExp(
  r'\b(official|video|audio|lyrics?|lyric|visuali[sz]er|testo|remaster(ed)?|'
  r'remastered|hd|hq|4k|m/v|mv|feat\.?|ft\.?|featuring|with|prod\.?|'
  r'radio edit|edit|single|album|version|versione|mono|stereo|explicit|'
  r'clean|from|dalla?|bonus|deluxe|karaoke|sottotitoli|sub)\b',
  caseSensitive: false,
);

/// What changes the song itself, its words or their timing: kept.
final _another = RegExp(
  r'\b(live|dal vivo|acoustic|acustic[ao]|unplugged|remix|cover|'
  r'slowed|sped up|nightcore|instrumental|strumentale|demo|orchestral)\b',
  caseSensitive: false,
);

final _brackets = RegExp(r'\s*[(\[{]([^)\]}]*)[)\]}]');
final _dash = RegExp(r'\s+[-–—|]\s+');
final _spaces = RegExp(r'\s+');
final _guests =
    RegExp(r'\s+(feat\.?|ft\.?|featuring)\s.*$', caseSensitive: false);

/// A channel's name rather than an artist's: "Queen - Topic", "AdeleVEVO".
final _channel =
    RegExp(r'(\s*-\s*topic|vevo|\s+official)$', caseSensitive: false);

/// [song] as a database of songs calls it: without what video sites and
/// record companies add to the title.
Song tidySong(Song song) {
  var artist = song.artist.replaceFirst(_channel, '').trim();
  var title = song.title.replaceAllMapped(_brackets, (m) {
    final aside = m[1]!;
    return _aside.hasMatch(aside) && !_another.hasMatch(aside) ? '' : m[0]!;
  }).replaceFirst(_guests, '');

  final parts = title.split(_dash);
  if (parts.length > 1) {
    final last = parts.last;
    if (_aside.hasMatch(last) && !_another.hasMatch(last)) {
      parts.removeLast();
    }
    // "Artist - Title", as videos are called.
    if (parts.length > 1 && (artist.isEmpty || sameName(parts.first, artist))) {
      artist = parts.removeAt(0).trim();
    }
    title = parts.join(' - ');
  }
  title = title.replaceAll(_spaces, ' ').trim();
  return Song(
    title: title.isEmpty ? song.title.trim() : title,
    artist: artist.isEmpty ? song.artist.trim() : artist,
    album: song.album,
    duration: song.duration,
  );
}

final _join = RegExp(
    r'\s*(,|&|;|/|\+|\bx\b|\be\b|\band\b|\bfeat\.?|\bft\.?)\s*',
    caseSensitive: false);

/// The first of several: what most databases know a song by.
String firstArtist(String artist) => artist
    .split(_join)
    .map((name) => name.trim())
    .firstWhere((name) => name.isNotEmpty, orElse: () => artist);

final _other = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

String _bare(String name) => foldForSearch(name).replaceAll(_other, '');

/// Whether [a] and [b] name the same title or artist, spelling, guests and
/// order aside.
bool sameName(String a, String b) {
  final whole = (_bare(a), _bare(b));
  if (whole.$1.isEmpty || whole.$2.isEmpty) {
    return false;
  }
  if (whole.$1 == whole.$2) {
    return true;
  }
  Set<String> names(String name) => {
        for (final part in name.split(_join))
          if (_bare(part).isNotEmpty) _bare(part),
      };
  return names(a).intersection(names(b)).isNotEmpty;
}
