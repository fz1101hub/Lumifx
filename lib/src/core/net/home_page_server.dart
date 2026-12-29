import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

/// A small page the phone serves on the home Wi-Fi while one of its
/// screens is open. Every request needs the code shown on the phone (in
/// the QR code's link); the server listens only on the phone's own address
/// on the local network, and stops with the screen.
abstract class HomePageServer {
  HomePageServer({math.Random? random})
      : code = _newCode(random ?? math.Random.secure());

  /// The code every request must carry.
  final String code;

  /// The page's language, and what a wrong code is told.
  String get language;
  String get wrongCode;

  HttpServer? _server;

  static String _newCode(math.Random random) =>
      List.generate(6, (_) => random.nextInt(10)).join();

  bool get isRunning => _server != null;

  /// Starts serving at [address]; the link to open (code included).
  Future<Uri> start(InternetAddress address, {int port = 0}) async {
    await stop();
    final server = await HttpServer.bind(address, port);
    _server = server;
    server.listen(_handle, onError: (Object _) {});
    return Uri(
      scheme: 'http',
      host: address.address,
      port: server.port,
      path: '/',
      queryParameters: {'c': code},
    );
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  /// Answers a [request] with the right code. True when the connection was
  /// taken over (a web socket), so it is not to be closed.
  Future<bool> respond(HttpRequest request);

  /// The page opened without the code, or with a [wrong] one: where to
  /// type it. Null to only say [wrongCode].
  String? codePage({required bool wrong}) => null;

  /// Wrong codes by guest: after [maxWrongCodes] that phone is not
  /// listened to any more, so the code cannot be guessed. The same one
  /// again (a page left open since last time) is no guess.
  static const maxWrongCodes = 20;
  final _wrongCodes = <String, Set<String>>{};

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers
      ..set('cache-control', 'no-store')
      ..set('x-content-type-options', 'nosniff')
      ..set('referrer-policy', 'no-referrer')
      // Nothing from anywhere else, whatever ends up in a page.
      ..set(
          'content-security-policy',
          "default-src 'none'; style-src 'unsafe-inline'; "
              "script-src 'unsafe-inline'; img-src 'self' data:; "
              "connect-src 'self' ws:; base-uri 'none'; form-action 'none'");
    var taken = false;
    try {
      final given = request.uri.queryParameters['c'];
      final guest = request.connectionInfo?.remoteAddress.address ?? '';
      if ((_wrongCodes[guest]?.length ?? 0) >= maxWrongCodes) {
        response.statusCode = HttpStatus.tooManyRequests;
        return;
      }
      if (given != code) {
        final typing = request.uri.path == '/'
            ? codePage(wrong: given != null && given.isNotEmpty)
            : null;
        if (given == null && typing != null) {
          writePage(response, typing);
          return;
        }
        (_wrongCodes[guest] ??= {}).add(given ?? '');
        response.statusCode = HttpStatus.forbidden;
        writePage(response, typing ?? page(wrongCode));
        return;
      }
      taken = await respond(request);
    } on Object {
      // The guest went away, or sent something that is not HTTP: nothing
      // to answer.
    } finally {
      if (!taken) {
        try {
          await response.close();
        } on Object {
          // Gone.
        }
      }
    }
  }

  static void writePage(HttpResponse response, String html) {
    response.headers.contentType = ContentType.html;
    response.write(html);
  }

  static String escape(String text) => const HtmlEscape().convert(text);

  /// [value] as JavaScript inside a page: nothing in it can close the
  /// script.
  static String js(Object? value) =>
      jsonEncode(value).replaceAll('<', r'\u003c');

  /// A page of LumiFX: its night sky, its lamp yellow.
  String page(String title, {String body = '', String style = ''}) =>
      '''<!doctype html>
<html lang="${escape(language)}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escape(title)}</title>
<style>
body{font-family:system-ui,sans-serif;background:#080c19;color:#f6f1e7;margin:0;padding:16px;max-width:640px;margin:auto}
h1{font-size:1.4em}h2{font-size:1.1em;margin-top:24px}
button{border:0;border-radius:16px;padding:14px 8px;font:inherit;color:#f6f1e7;background:#1b2444;min-height:56px}
$style
</style></head><body><h1>${escape(title)}</h1>$body</body></html>''';

  /// The phone's address on the home network (a private IPv4 one), if
  /// any.
  static Future<InternetAddress?> lanAddress() async {
    try {
      final interfaces =
          await NetworkInterface.list(type: InternetAddressType.IPv4);
      // Wi-Fi first: a mobile network may give a private address too.
      for (final interface in byWifiFirst(interfaces, (i) => i.name)) {
        for (final address in interface.addresses) {
          if (isPrivate(address)) {
            return address;
          }
        }
      }
    } on Object {
      // No network: nothing to serve on.
    }
    return null;
  }

  /// [interfaces] with Wi-Fi (`wlan0` on Android, `en0` on an iPhone)
  /// and cable first, and without the mobile network's and the VPNs'.
  static List<T> byWifiFirst<T>(List<T> interfaces, String Function(T) nameOf) {
    int rank(T i) => switch (nameOf(i).toLowerCase()) {
          'en0' => 0,
          final name when name.startsWith('wl') => 0,
          final name when _elsewhere.any(name.startsWith) => 2,
          _ => 1,
        };
    return [
      for (final wanted in [0, 1])
        for (final i in interfaces)
          if (rank(i) == wanted) i,
    ];
  }

  static const _elsewhere = [
    'rmnet', 'ccmni', 'pdp_ip', 'ppp', 'tun', 'utun', 'ipsec', 'v4-', //
    'clat', 'dummy',
  ];

  /// 10/8, 172.16/12 or 192.168/16: a home network, never the internet.
  static bool isPrivate(InternetAddress address) {
    final b = address.rawAddress;
    if (address.type != InternetAddressType.IPv4 || b.length != 4) {
      return false;
    }
    return b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168);
  }
}
