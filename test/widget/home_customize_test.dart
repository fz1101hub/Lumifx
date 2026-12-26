import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/phone_window.dart';
import '../support/pump_app.dart';

void main() {
  usePhoneWindow();

  testWidgets('the home shows first what is pinned and not what is hidden',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final preferences = await pumpLumiFx(tester);
    expect(find.text('First for you'), findsNothing);

    await scrollTo(tester, find.text('Customise the home'));
    await tester.tap(find.text('Customise the home'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await scrollTo(tester, find.byTooltip('Keep Cinema mode first'));
    await tester.tap(find.byTooltip('Keep Cinema mode first'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byTooltip('Hide Weather lights'), step: -200);
    await tester.tap(find.byTooltip('Hide Weather lights'));
    await tester.pumpAndSettle();
    expect(preferences.homePinned, ['cinema']);
    expect(preferences.homeHidden, {'weather'});
    expect(find.byTooltip('Show Weather lights'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('First for you'), step: -200);
    // First, and no longer among the others too.
    expect(find.text('Cinema mode'), findsOneWidget);
    await scrollTo(tester, find.text('NFC stickers'));
    expect(find.text('Weather lights'), findsNothing);
    expect(find.text('Cinema mode'), findsNothing);

    // Hidden is not lost: the search finds it, and opens it.
    await tester.tap(find.byTooltip('Search effects and features'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'weather');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weather lights'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Weather lights'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('what is pinned is dragged into order, and reset',
      (tester) async {
    final preferences = await pumpLumiFx(tester);
    await preferences.setPinned('moon', true);
    await preferences.setPinned('cinema', true);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Customise the home'));
    await tester.tap(find.text('Customise the home'));
    await tester.pumpAndSettle();

    final handles = find.byIcon(Icons.drag_handle);
    expect(handles, findsNWidgets(2));
    final drag = await tester.startGesture(tester.getCenter(handles.last));
    await tester.pump(const Duration(milliseconds: 200));
    await drag.moveBy(const Offset(0, -40));
    await tester.pump(const Duration(milliseconds: 200));
    await drag.moveBy(const Offset(0, -60));
    await tester.pump(const Duration(milliseconds: 200));
    await drag.up();
    await tester.pumpAndSettle();
    expect(preferences.homePinned, ['cinema', 'moon']);

    await tester.tap(find.byTooltip('Back to the original home'));
    await tester.pumpAndSettle();
    expect(preferences.homePinned, isEmpty);
    expect(find.byIcon(Icons.drag_handle), findsNothing);
  });
}
