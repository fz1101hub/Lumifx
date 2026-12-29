import 'package:flutter/widgets.dart';

import '../../core/effects/effect.dart';
import '../../core/effects/effect_event.dart';
import '../common/app_text.dart';
import '../effects/read_along.dart';
import '../library/effect_library.dart';
import '../library/preferences_controller.dart';

/// Stories in two languages: each sentence in the app's language, then in
/// another of those the app speaks.
abstract final class TwoLanguages {
  /// Each language by its own name.
  static const names = {
    'en': 'English',
    'it': 'Italiano',
    'de': 'Deutsch',
    'fr': 'Français',
    'es': 'Español',
    'nl': 'Nederlands',
    'pt': 'Português',
    'ja': '日本語',
  };

  /// The second language chosen; null when there is none, or it is the
  /// app's own [language].
  static String? chosen(PreferencesController preferences, String language) =>
      switch (preferences.secondLanguage) {
        final second? when second != language && names.containsKey(second) =>
          second,
        _ => null,
      };

  /// What [lines] of [effect] are in [second], line by line; null for those
  /// that are the same in both (a story the user wrote, a name). Empty when
  /// the story does not tell itself line by line.
  static List<String?> of(
    LightingEffect effect,
    List<(int, String)> lines,
    String? second,
    EffectLibrary library, {
    bool spoken = false,
  }) {
    if (second == null || !narrationLeads(effect)) {
      return const [];
    }
    var other =
        narrationOf(effect, lookupAppLocalizations(Locale(second)), library);
    if (spoken) {
      other = spokenLinesOf(effect, other);
    }
    // A page may leave out the lines that say nothing.
    final byTime = {for (final (at, text) in other) at: text};
    return [
      for (final (at, text) in lines)
        switch (byTime[at]) {
          final said? when said.isNotEmpty && said != text => said,
          _ => null,
        },
    ];
  }

  /// The lights of the line of [effect] told from second [at] to second
  /// [until], to be seen again as the second language says it: the thunder
  /// flashes with "fulmine", and again with "lightning". They are laid over
  /// the background the room has at [now]. Null when the line has none of
  /// its own.
  static LightingEffect? echo(
    LightingEffect effect, {
    required int at,
    required int until,
    required Duration now,
  }) {
    final from = Duration(seconds: at);
    final to = Duration(seconds: until);
    final own = [
      for (final event in effect.events)
        if (event.type != EffectEventTypes.ambientPalette &&
            event.at >= from &&
            event.at < to)
          EffectEvent(
            at: event.at - from,
            duration: event.duration,
            type: event.type,
            parameters: event.parameters,
          ),
    ];
    if (own.isEmpty) {
      return null;
    }
    final length = own.fold(
        const Duration(seconds: 1),
        (longest, event) => event.at + event.duration > longest
            ? event.at + event.duration
            : longest);
    final background = effect.events
        .where((e) => e.type == EffectEventTypes.ambientPalette && e.at <= now)
        .lastOrNull;
    return LightingEffect(
      id: '${LightingEffect.generatedPrefix}echo:${effect.id}:$at',
      name: effect.name,
      kind: effect.kind,
      isLooping: false,
      loopDuration: length + echoTail,
      events: [
        if (background != null)
          EffectEvent(
            at: Duration.zero,
            duration: length + echoTail,
            type: background.type,
            parameters: background.parameters,
          ),
        ...own,
      ],
    );
  }

  /// How long the lights of an echo take to give the room back.
  static const echoTail = Duration(milliseconds: 600);
}
