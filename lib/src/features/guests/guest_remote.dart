import 'dart:async';
import 'dart:io';

import '../../core/net/home_page_server.dart';

/// Something a guest may pick: an effect, a colour, or stop.
class GuestPick {
  const GuestPick.effect(String this.effectId)
      : color = null,
        stop = false;
  const GuestPick.color(String this.color)
      : effectId = null,
        stop = false;
  const GuestPick.stop()
      : effectId = null,
        color = null,
        stop = true;

  final String? effectId;
  final String? color;
  final bool stop;
}

/// The words on the guests' page, in the phone's language.
class GuestPageText {
  const GuestPageText({
    required this.title,
    required this.colours,
    required this.effects,
    required this.stop,
    required this.done,
    required this.wrongCode,
    required this.language,
  });

  final String title;
  final String colours;
  final String effects;
  final String stop;
  final String done;
  final String wrongCode;
  final String language;
}

/// A remote for guests: a small page served on the home Wi-Fi while the
/// phone shows it (see [HomePageServer]), to pick a colour or an effect
/// from a safe list.
class GuestRemote extends HomePageServer {
  GuestRemote({
    required this.effects,
    required this.colors,
    required this.text,
    required this.onPick,
    super.random,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// The effects offered: id and name, all without rapid flashes.
  final List<({String id, String name})> effects;

  /// The colours offered: `#RRGGBB` and name.
  final List<({String hex, String name})> colors;
  final GuestPageText text;
  final void Function(GuestPick pick) onPick;
  final DateTime Function() _clock;

  /// A guest's picks are this far apart at least.
  static const gap = Duration(milliseconds: 1500);

  DateTime? _lastPick;

  @override
  String get language => text.language;

  @override
  String get wrongCode => text.wrongCode;

  @override
  Future<bool> respond(HttpRequest request) async {
    final response = request.response;
    switch ((request.method, request.uri.path)) {
      case ('GET', '/'):
        HomePageServer.writePage(response, _remotePage());
      case ('POST', '/pick'):
        final pick = _pickOf(request.uri.queryParameters);
        if (pick == null) {
          response.statusCode = HttpStatus.badRequest;
          return false;
        }
        final now = _clock();
        final last = _lastPick;
        if (last != null && now.difference(last) < gap) {
          response.statusCode = HttpStatus.tooManyRequests;
          return false;
        }
        _lastPick = now;
        onPick(pick);
        response.statusCode = HttpStatus.noContent;
      default:
        response.statusCode = HttpStatus.notFound;
    }
    return false;
  }

  /// Only what the list offers.
  GuestPick? _pickOf(Map<String, String> query) {
    if (query['stop'] == '1') {
      return const GuestPick.stop();
    }
    final effect = query['effect'];
    if (effect != null && effects.any((e) => e.id == effect)) {
      return GuestPick.effect(effect);
    }
    final color = query['color'];
    if (color != null && colors.any((c) => c.hex == color)) {
      return GuestPick.color(color);
    }
    return null;
  }

  static const _style = '''
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(84px,1fr));gap:10px}
button.c{color:#000;font-weight:600}
#stop{width:100%;margin-top:24px;background:#3a4570}
#done{position:fixed;left:16px;right:16px;bottom:16px;padding:12px;border-radius:12px;background:#ffc96b;color:#000;text-align:center;display:none}''';

  String _remotePage() {
    const escape = HomePageServer.escape;
    final buttons = StringBuffer()
      ..write('<h2>${escape(text.colours)}</h2><div class="grid">');
    for (final c in colors) {
      buttons.write('<button class="c" style="background:${c.hex}" '
          'data-k="color" data-v="${escape(c.hex)}">'
          '${escape(c.name)}</button>');
    }
    buttons.write('</div><h2>${escape(text.effects)}</h2>'
        '<div class="grid">');
    for (final e in effects) {
      buttons.write('<button data-k="effect" data-v="${escape(e.id)}">'
          '${escape(e.name)}</button>');
    }
    buttons
      ..write('</div><button id="stop" data-k="stop" data-v="1">'
          '${escape(text.stop)}</button>')
      ..write('<div id="done">${escape(text.done)}</div>')
      ..write('<script>'
          'const code=${HomePageServer.js(code)};'
          'document.querySelectorAll("button").forEach(b=>b.onclick=()=>{'
          'const p=new URLSearchParams({c:code});p.set(b.dataset.k,b.dataset.v);'
          'fetch("/pick?"+p,{method:"POST"}).then(r=>{if(r.ok){'
          'const d=document.getElementById("done");d.style.display="block";'
          'setTimeout(()=>d.style.display="none",1500);}});});'
          '</script>');
    return page(text.title, body: buttons.toString(), style: _style);
  }
}
