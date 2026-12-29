import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/speech/speaker.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../effects/effect_list_screen.dart';
import '../../core/effects/effect.dart';
import '../home/feature_art.dart';
import '../library/preferences_controller.dart';
import '../settings/voice_screen.dart';
import 'two_languages.dart';

/// Chooses the second language of the stories, and lets it be heard.
class TwoLanguagesScreen extends StatefulWidget {
  const TwoLanguagesScreen({super.key});

  @override
  State<TwoLanguagesScreen> createState() => _TwoLanguagesScreenState();
}

class _TwoLanguagesScreenState extends State<TwoLanguagesScreen>
    with WidgetsBindingObserver {
  late Speaker _speaker;
  late PreferencesController _preferences;

  /// The phone's voices for the language chosen; null while they are
  /// looked up.
  List<SpeechVoice>? _voices;
  String? _looked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speaker = AppScope.of(context).speaker;
    _preferences = AppScope.of(context).preferences;
    unawaited(_look());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // A voice may have been downloaded meanwhile.
      _looked = null;
      unawaited(_look());
    }
  }

  @override
  void deactivate() {
    unawaited(_speaker.stop());
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String get _own => Localizations.localeOf(context).languageCode;
  String? get _second => TwoLanguages.chosen(_preferences, _own);

  Future<void> _look() async {
    final second = _second;
    if (second == _looked) {
      return;
    }
    _looked = second;
    if (second == null) {
      setState(() => _voices = null);
      return;
    }
    final voices = await _speaker.voices(speechLanguage(second));
    if (mounted && second == _looked) {
      setState(() => _voices = voices);
    }
  }

  Future<void> _choose(String? language) async {
    await _preferences.setSecondLanguage(language);
    if (!mounted) {
      return;
    }
    unawaited(_look());
    unawaited(_try());
  }

  /// One line in the app's language, then in the other.
  Future<void> _try() async {
    final second = _second;
    final own = _own;
    await _speaker.stop();
    if (second == null) {
      return;
    }
    for (final language in [own, second]) {
      await _speaker.speak(
        lookupAppLocalizations(Locale(language)).storytellerVoiceSample,
        speechLanguage(language),
        style: SpeechStyle.story,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.twoLanguages)),
      body: ListenableBuilder(
        listenable: _preferences,
        builder: (context, _) {
          final second = _second;
          return ListView(
            padding: context.pageInsets(),
            children: [
              const FeatureBanner('twoLanguages'),
              Text(l10n.twoLanguagesDescription,
                  style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
              for (final (code, name) in [
                (null, l10n.twoLanguagesOff),
                for (final MapEntry(:key, :value) in TwoLanguages.names.entries)
                  if (key != _own) (key, value),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(second == code
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off),
                  title: Text(name),
                  selected: second == code,
                  onTap: () => _choose(code),
                ),
              if (second != null) ...[
                const SizedBox(height: 8),
                if (!_preferences.readAloud)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.record_voice_over_outlined),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l10n.twoLanguagesNeedsVoice)),
                        TextButton(
                          onPressed: () => _preferences.setReadAloud(true),
                          child: Text(l10n.turnOn),
                        ),
                      ],
                    ),
                  ),
                if (_voices case final voices? when voices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: theme.colorScheme.tertiary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(l10n.twoLanguagesNoVoice(
                              TwoLanguages.names[second]!)),
                        ),
                      ],
                    ),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: _try,
                  icon: const Icon(Icons.volume_up_outlined),
                  label: Text(l10n.twoLanguagesTry),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => VoiceScreen(language: second)),
                  ),
                  icon: const Icon(Icons.record_voice_over_outlined),
                  label: Text(l10n.storytellerVoice),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56)),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EffectListScreen(
                          title: l10n.stories, kind: EffectKind.story),
                    ),
                  ),
                  icon: const Icon(Icons.auto_stories_outlined),
                  label: Text(l10n.twoLanguagesStories),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Leads to the choice, saying what is chosen now.
class SecondLanguageTile extends StatelessWidget {
  const SecondLanguageTile({this.contentPadding, super.key});

  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final second = TwoLanguages.chosen(AppScope.of(context).preferences,
        Localizations.localeOf(context).languageCode);
    return ListTile(
      contentPadding: contentPadding,
      leading: const Icon(Icons.translate),
      title: Text(l10n.twoLanguages),
      subtitle: Text(TwoLanguages.names[second] ?? l10n.twoLanguagesSubtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const TwoLanguagesScreen()),
      ),
    );
  }
}
