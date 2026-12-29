import 'package:lumifx/src/features/shortcuts/home_widgets.dart';

class FakeHomeWidgets implements HomeWidgets {
  String? title;
  String? empty;
  List<WidgetEffect> effects = const [];
  int updates = 0;

  @override
  Future<void> update({
    required String title,
    required String empty,
    required List<WidgetEffect> effects,
  }) async {
    this.title = title;
    this.empty = empty;
    this.effects = effects;
    updates++;
  }

  List<WidgetCountdown> countdowns = const [];
  CountdownWords? words;
  int countdownUpdates = 0;
  bool pinnable = false;
  int pins = 0;

  @override
  Future<void> updateCountdowns(
      CountdownWords words, List<WidgetCountdown> countdowns) async {
    this.words = words;
    this.countdowns = countdowns;
    countdownUpdates++;
  }

  @override
  Future<bool> canPin() async => pinnable;

  @override
  Future<void> pinCountdown() async => pins++;
}
