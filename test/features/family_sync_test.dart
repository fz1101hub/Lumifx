import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/family/family_sync.dart';
import 'package:lumifx/src/features/library/preferences_controller.dart';
import 'package:lumifx/src/features/library/user_scene.dart';
import 'package:lumifx/src/features/routines/child.dart';

UserScene _scene(String id, String name) => UserScene(
    id: '${UserScene.idPrefix}$id',
    name: name,
    colors: const ['#FF0000', '#00FF00']);

void main() {
  test('both phones end up with the same things', () {
    final a = FamilyBundle(
      scenes: [_scene('1', 'Sunset'), _scene('2', 'Old name')],
      favorites: const ['ocean'],
      children: const [Child(id: '', name: 'Mia')],
    );
    final b = FamilyBundle(
      scenes: [_scene('2', 'New name'), _scene('3', 'Forest')],
      favorites: const ['fire', 'ocean'],
      children: const [
        Child(id: '', name: 'Mia'),
        Child(id: 'c2', name: 'Leo')
      ],
    );
    final onA = FamilyBundle.merge(a, b);
    final onB = FamilyBundle.merge(b, a);
    String names(FamilyBundle x) =>
        ([for (final s in x.scenes) '${s.id}=${s.name}']..sort()).join(',');
    expect(names(onA.merged), names(onB.merged),
        reason: 'the same version wins on both');
    expect(onA.merged.scenes, hasLength(3));
    expect(onA.merged.favorites, ['ocean', 'fire']);
    expect([for (final c in onA.merged.children) c.name], ['Mia', 'Leo']);
    expect([for (final c in onA.merged.children) c.id], ['', 'c2']);
    expect(onA.changes, greaterThan(0));
    expect(FamilyBundle.merge(onA.merged, onB.merged).changes, 0,
        reason: 'once in sync, nothing more to do');
  });

  test('two phones exchange their things over the home network', () async {
    final host = PreferencesController(store: InMemoryKeyValueStore());
    await host.saveUserScene(_scene('1', 'Sunset'));
    await host.toggleFavorite('ocean');
    final guest = PreferencesController(store: InMemoryKeyValueStore());
    await guest.saveUserScene(_scene('3', 'Forest'));
    await guest.addChild('Leo');

    var joined = 0;
    final sharing = FamilySyncHost(
      mine: () => FamilyBundle.of(host),
      onJoined: (theirs) async =>
          joined += (await FamilyBundle.mergeInto(host, theirs)).changes,
      code: '123456',
    );
    await sharing.start(InternetAddress.loopbackIPv4);
    addTearDown(sharing.stop);

    await expectLater(
        FamilySync.join(
            '127.0.0.1', sharing.port!, '654321', FamilyBundle.of(guest)),
        throwsA(anything),
        reason: 'a wrong code gets nothing');

    final theirs = await FamilySync.join(
        '127.0.0.1', sharing.port!, '123456', FamilyBundle.of(guest));
    await FamilyBundle.mergeInto(guest, theirs);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    for (final phone in [host, guest]) {
      expect({for (final s in phone.userScenes) s.name}, {'Sunset', 'Forest'});
      expect(phone.favorites, ['ocean']);
      expect([for (final c in phone.children) c.name], ['Leo']);
    }
    expect(joined, greaterThan(0));
  });

  Future<PreferencesController> phone() async {
    final preferences = PreferencesController(store: InMemoryKeyValueStore());
    await preferences.load();
    return preferences;
  }

  /// One exchange, both ways.
  Future<void> sync(PreferencesController a, PreferencesController b) async {
    final fromA = FamilyBundle.fromJson(
        jsonDecode(jsonEncode(FamilyBundle.of(a).toJson())))!;
    final fromB = FamilyBundle.fromJson(
        jsonDecode(jsonEncode(FamilyBundle.of(b).toJson())))!;
    await FamilyBundle.mergeInto(a, fromB);
    await FamilyBundle.mergeInto(b, fromA);
  }

  List<String> namesOf(PreferencesController phone) =>
      [for (final c in phone.children) c.name]..sort();

  test('the first child of each phone stays who they are', () async {
    final a = await phone();
    final mia = await a.addChild('Mia');
    a.earnStar('2026-10-18:morning');
    final b = await phone();
    final leo = await b.addChild('Leo');
    b.earnStar('2026-10-18:evening');
    expect((mia, leo), ('', ''), reason: 'the same id on both phones');

    await sync(a, b);
    for (final p in [a, b]) {
      expect(namesOf(p), ['Leo', 'Mia']);
      expect({for (final c in p.children) c.id}, hasLength(2));
    }
    expect(a.children.firstWhere((c) => c.id == '').name, 'Mia');
    expect(b.children.firstWhere((c) => c.id == '').name, 'Leo');
    expect(a.starsOf(''), {'2026-10-18:morning'});
    expect(b.starsOf(''), {'2026-10-18:evening'});
    // Again and again, still two.
    await sync(a, b);
    await sync(b, a);
    expect(namesOf(a), ['Leo', 'Mia']);
    expect(namesOf(b), ['Leo', 'Mia']);
  });

  test('a child both phones made by the same name is one, also renamed',
      () async {
    final a = await phone();
    await a.addChild('Mia');
    final b = await phone();
    await b.addChild('mia ');
    await sync(a, b);
    expect(a.children.single.uid, b.children.single.uid);
    await a.renameChild('', 'Mia Rose');
    await sync(a, b);
    expect(namesOf(a), ['Mia Rose']);
    expect(namesOf(b), ['Mia Rose']);
  });

  test('the later edit wins and what was deleted stays deleted', () async {
    final a = await phone();
    final b = await phone();
    await a.saveUserScene(_scene('1', 'Zebra'));
    await a.saveUserScene(_scene('2', 'Beach'));
    await a.toggleFavorite('ocean');
    await sync(a, b);
    expect(b.userScenes, hasLength(2));

    // Renamed on one phone, to a name that sorts before the old one.
    await b.saveUserScene(_scene('1', 'Aardvark'));
    await a.deleteUserScene('${UserScene.idPrefix}2');
    await b.toggleFavorite('ocean');
    await sync(a, b);
    for (final p in [a, b]) {
      expect([for (final s in p.userScenes) s.name], ['Aardvark']);
      expect(p.favorites, isEmpty);
    }

    // Wanted again: a later change than the deletion.
    await a.toggleFavorite('ocean');
    await sync(a, b);
    expect(b.favorites, ['ocean']);
  });

  test('times and deletions survive a restart', () async {
    final store = InMemoryKeyValueStore();
    final before = PreferencesController(store: store);
    await before.load();
    await before.saveUserScene(_scene('1', 'Sunset'));
    await before.saveUserScene(_scene('2', 'Beach'));
    await before.deleteUserScene('${UserScene.idPrefix}2');
    final after = PreferencesController(store: store);
    await after.load();
    expect(after.familyTimes, before.familyTimes);
    expect(after.familyGone.keys, ['scene:${UserScene.idPrefix}2']);
  });

  test('a child removed here is not brought back, nor removed there', () async {
    final a = await phone();
    await a.addChild('Mia');
    await a.addChild('Leo');
    final b = await phone();
    await sync(a, b);
    expect(namesOf(b), ['Leo', 'Mia']);
    await a.removeChild(a.children.last.id);
    await sync(a, b);
    expect(namesOf(a), ['Mia']);
    expect(namesOf(b), ['Leo', 'Mia'], reason: 'with their stars there');
  });

  test('children there is no room for are named, one\'s own never go',
      () async {
    final a = await phone();
    for (final name in ['A', 'B', 'C', 'D']) {
      await a.addChild(name);
    }
    final b = await phone();
    for (final name in ['E', 'F', 'G', 'H']) {
      await b.addChild(name);
    }
    final result = await FamilyBundle.mergeInto(a, FamilyBundle.of(b));
    expect(a.children, hasLength(Child.maxChildren));
    expect(namesOf(a).take(4), ['A', 'B', 'C', 'D']);
    expect(result.leftOut, ['G', 'H']);
    expect(result.changes, 2);
  });

  test('after a few wrong codes sharing stops', () async {
    var blocked = 0;
    final sharing = FamilySyncHost(
      mine: () => const FamilyBundle(),
      onJoined: (_) => fail('nobody had the code'),
      onBlocked: () => blocked++,
      code: '123456',
    );
    await sharing.start(InternetAddress.loopbackIPv4);
    addTearDown(sharing.stop);
    final port = sharing.port!;
    for (var i = 0; i < FamilySyncHost.maxWrongCodes; i++) {
      await expectLater(
          FamilySync.join('127.0.0.1', port, '00000$i', const FamilyBundle()),
          throwsA(anything));
    }
    expect(blocked, 1);
    expect(sharing.port, isNull);
    await expectLater(
        FamilySync.join('127.0.0.1', port, '123456', const FamilyBundle()),
        throwsA(anything),
        reason: 'too late, also with the right one');
  });

  test('only addresses at home are synced with', () async {
    for (final home in ['192.168.1.20', '10.0.0.7', '172.16.3.4']) {
      expect(FamilySync.isHome(home), isTrue, reason: home);
    }
    for (final away in ['8.8.8.8', 'example.com', '172.40.0.1', '']) {
      expect(FamilySync.isHome(away), isFalse, reason: away);
    }
    await expectLater(
        FamilySync.join('8.8.8.8', 80, '123456', const FamilyBundle()),
        throwsA(isA<FamilySyncException>()));
  });

  test('nothing goes to a phone that does not know the code', () async {
    final heard = <int>[];
    // Says yes to everything, as a LumiFX phone would.
    final fake = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(fake.close);
    fake.listen((socket) {
      var lines = 0;
      socket.listen((data) {
        heard.addAll(data);
        lines++;
        socket.write(lines == 1 ? '${'a' * 32}\n' : '${'b' * 64}\n');
      }, onError: (_) {});
    });
    final mine = await phone();
    await mine.addChild('Mia');
    await expectLater(
        FamilySync.join(
            '127.0.0.1', fake.port, 'ABCDEFGHJK', FamilyBundle.of(mine)),
        throwsA(isA<FamilySyncException>()));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(heard, isNotEmpty);
    final text = utf8.decode(heard, allowMalformed: true);
    expect(text, isNot(contains('Mia')));
    expect(text, isNot(contains('ABCDEFGHJK')), reason: 'nor is the code said');
    expect(heard.length, lessThan(200), reason: 'a hello and a proof');
  });

  test('who listens on the Wi-Fi hears no names', () async {
    final host = await phone();
    await host.addChild('Mia');
    final guest = await phone();
    await guest.addChild('Leo');
    final sharing =
        FamilySyncHost(mine: () => FamilyBundle.of(host), onJoined: (_) {});
    await sharing.start(InternetAddress.loopbackIPv4);
    addTearDown(sharing.stop);

    // In the middle, passing everything on.
    final heard = <int>[];
    final middle = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(middle.close);
    middle.listen((from) async {
      final to = await Socket.connect('127.0.0.1', sharing.port!);
      from.listen((data) {
        heard.addAll(data);
        to.add(data);
      }, onDone: to.destroy, onError: (_) {});
      to.listen((data) {
        heard.addAll(data);
        from.add(data);
      }, onDone: from.destroy, onError: (_) {});
    });
    final typed = sharing.code.toLowerCase().replaceRange(5, 5, ' - ');
    final theirs = await FamilySync.join(
        '127.0.0.1', middle.port, typed, FamilyBundle.of(guest));
    expect(theirs.children.single.name, 'Mia');
    final text = utf8.decode(heard, allowMalformed: true);
    for (final secret in ['Mia', 'Leo', 'children', sharing.code]) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('a code is long, and easy to read aloud', () {
    final codes = {for (var i = 0; i < 50; i++) FamilySync.newCode()};
    expect(codes, hasLength(50));
    for (final code in codes) {
      expect(code, matches(RegExp(r'^[2-9A-HJ-NP-Z]{10}$')));
      expect(FamilySync.tidyCode(' ${code.toLowerCase()}-'), code);
    }
  });
}
