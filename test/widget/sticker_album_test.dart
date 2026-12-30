import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumifx/src/features/effects/effect_player_screen.dart';
import 'package:lumifx/src/features/stickers/sticker_album_screen.dart';
import 'package:lumifx/src/features/stickers/sticker_art.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('the notice of a sticker goes away by itself', (tester) async {
    final preferences = await pumpLumiFx(tester);
    await preferences.addChild('Mia');
    preferences.earnSticker('simon');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('A sticker for Mia!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('A sticker for Mia!'), findsNothing);
  });

  testWidgets('a packet arrives, is torn open and goes in the album',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final preferences = await pumpLumiFx(tester);
    // Nobody collects here: no message about stickers.
    preferences.earnSticker('morse');
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    await preferences.addChild('Mia');
    preferences.earnSticker('story:cinderella');
    await tester.pumpAndSettle();
    expect(find.text('A sticker for Mia!'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(StickerAlbumScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    // The first child takes over what was won before there were profiles.
    expect(find.text('2 packets to open!'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await tester.tap(find.text('2 packets to open!'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the packet to tear it open'), findsOneWidget);
    await tester.tap(find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is StickerPacketPainter));
    await tester.pumpAndSettle();
    expect(find.text('A new sticker!'), findsOneWidget);
    expect(preferences.stickerPacketsOf(''), hasLength(1));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(preferences.stickerPacketsOf(''), isEmpty);
    expect(find.textContaining('to open!'), findsNothing);
    expect(find.textContaining('2 of '), findsOneWidget);

    // From a sticker to its story.
    final slot = find.bySemanticsLabel('Cinderella at Midnight');
    await tester.scrollUntilVisible(slot, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(slot);
    await tester.pumpAndSettle();
    await tester.tap(slot);
    await tester.pumpAndSettle();
    expect(find.text('Won once. 2 more times and it turns golden.'),
        findsOneWidget);
    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();
    expect(find.byType(EffectPlayerScreen), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Play'), 100,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Play'), findsOneWidget);
    semantics.dispose();
  });
}
