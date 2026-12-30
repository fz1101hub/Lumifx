import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../common/health.dart';
import '../../app_scope.dart';
import '../../core/color/light_color.dart';
import '../../core/net/home_page_server.dart';
import '../../core/problems.dart';
import '../../core/speech/speaker.dart';
import '../common/announced.dart';
import '../common/app_text.dart';
import '../common/cover.dart';
import '../common/layout.dart';
import '../common/light_art.dart';
import '../common/look.dart';
import '../effects/light_color_ui.dart';
import '../effects/playback_controller.dart';
import '../home/feature_art.dart';
import '../learn/colour_words.dart';
import '../learn/farm_screen.dart';
import 'family_quiz.dart';
import 'quiz_phones.dart';

/// The family quiz: questions read aloud, teams buzz on the phone in their
/// colour (the room lights up in it), a grown-up says right or wrong. Or
/// everyone buzzes from their own phone (see [QuizPhones]).
class FamilyQuizScreen extends StatefulWidget {
  const FamilyQuizScreen({this.seed, this.address, super.key});

  /// Fixes the questions (tests).
  final int? seed;

  /// Where to serve the players' page instead of the phone's Wi-Fi address
  /// (tests).
  final InternetAddress? address;

  static String _capitalised(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  static String question(
          AppLocalizations l10n, String language, QuizQuestion q) =>
      switch (q) {
        SoundQuestion(:final animal) =>
          l10n.farmWhoSays(FarmScreen.soundOf(l10n, animal)),
        ColourQuestion() => l10n.quizWhatColour,
        SumQuestion(:final a, :final b, op: SumOp.plus) => l10n.quizPlus(a, b),
        SumQuestion(:final a, :final b, op: SumOp.minus) =>
          l10n.quizMinus(a, b),
        SumQuestion(:final a, :final b, op: SumOp.times) =>
          l10n.quizTimes(a, b),
        MixQuestion(:final a, :final b) =>
          l10n.quizMix(a.word(language), b.word(language)),
      };

  static String answer(
          AppLocalizations l10n, String language, QuizQuestion q) =>
      _capitalised(switch (q) {
        SoundQuestion(:final animal) => FarmScreen.nameOf(l10n, animal),
        ColourQuestion(:final colour) => colour.word(language),
        SumQuestion() => '${q.answer}',
        MixQuestion(:final mix) => mix.word(language),
      });

  @override
  State<FamilyQuizScreen> createState() => _FamilyQuizScreenState();
}

class _FamilyQuizScreenState extends State<FamilyQuizScreen> {
  late final _random =
      widget.seed == null ? math.Random() : math.Random(widget.seed);
  var _pack = QuizPack.kids;
  var _teams = 2;

  /// The players' own phones, from the moment they can join.
  QuizPhones? _phones;
  Uri? _link;
  var _withPhones = false;
  var _noWifi = false;

  List<QuizQuestion>? _questions;
  var _index = 0;
  var _scores = <int>[];

  /// The team answering now.
  int? _buzzed;

  /// The question was answered right: the next one is coming.
  var _answered = false;

  /// Teams that got this question wrong.
  final _out = <int>{};
  var _generation = 0;

  /// What the QR code holds (tests).
  @visibleForTesting
  Uri? get playersLink => _link;

  String get _language => Localizations.localeOf(context).languageCode;

  /// Teams on this phone, or players with their own.
  int get _sides => _phones?.players.length ?? _teams;

  LearnColour _colourOf(int side) =>
      _phones?.players[side].colour ?? FamilyQuiz.teams[side];

  /// Said when a side is first, and written on its button.
  String _turnOf(int side) => switch (_phones) {
        final phones? => phones.players[side].name,
        null => context.l10n.quizTeamTurn(_colourOf(side).word(_language)),
      };

  String _winnerOf(int side) => switch (_phones) {
        final phones? => context.l10n.quizWinnerName(phones.players[side].name),
        null => context.l10n.quizWinner(_colourOf(side).word(_language)),
      };

  /// Opens the page the players join from.
  Future<void> _openPhones() async {
    final l10n = context.l10n;
    setState(() {
      _noWifi = false;
      _link = null;
    });
    final address = widget.address ?? await HomePageServer.lanAddress();
    if (!mounted) {
      return;
    }
    if (address == null) {
      setState(() => _noWifi = true);
      return;
    }
    final phones = QuizPhones(
      text: (
        title: l10n.familyQuiz,
        name: l10n.quizPageName,
        join: l10n.quizPageJoin,
        full: l10n.quizPageFull,
        lost: l10n.quizPageLost,
        wrongCode: l10n.guestPageWrongCode,
        language: _language,
      ),
      onBuzz: _buzz,
    );
    try {
      final link = await phones.start(address);
      if (!mounted) {
        phones.dispose();
        return;
      }
      phones.addListener(_onPhones);
      setState(() {
        _phones = phones;
        _link = link;
      });
      _tellPhones();
    } on Object catch (error) {
      noteProblem('Quiz phones', error);
      phones.dispose();
      if (mounted) {
        setState(() => _noWifi = true);
      }
    }
  }

  void _closePhones() {
    _phones
      ?..removeListener(_onPhones)
      ..dispose();
    setState(() {
      _phones = null;
      _link = null;
    });
  }

  /// Someone joined, left or came back.
  void _onPhones() {
    final joined = _sides - _scores.length;
    setState(() {
      if (_questions != null && joined > 0) {
        _scores = [..._scores, for (var i = 0; i < joined; i++) 0];
      }
    });
    _tellPhones();
  }

  /// Shows each player where the quiz is.
  void _tellPhones() {
    final phones = _phones;
    if (phones == null) {
      return;
    }
    final l10n = context.l10n;
    final questions = _questions;
    if (questions == null) {
      phones.show((_) => QuizView(big: l10n.quizPageWait));
      return;
    }
    if (_index >= questions.length) {
      final scores = phones.ranking(_scores);
      final result = _result();
      phones.show((_) => QuizView(big: result, scores: scores));
      return;
    }
    final question =
        FamilyQuizScreen.question(l10n, _language, questions[_index]);
    final buzzed = _buzzed;
    final answer = l10n.quizAnswer(
        FamilyQuizScreen.answer(l10n, _language, questions[_index]));
    phones.show(
      (player) => QuizView(
        top: question,
        big: _answered
            ? player == buzzed
                ? l10n.colourWordsRight
                : answer
            : buzzed == player
                ? l10n.quizPageYou
                : buzzed != null
                    ? l10n.quizPageOther(phones.players[buzzed].name)
                    : _out.contains(player)
                        ? l10n.quizPageOut
                        : l10n.quizPageBuzz,
        canBuzz: buzzed == null && !_out.contains(player),
        isTurn: buzzed == player,
      ),
      open: {
        if (buzzed == null)
          for (var i = 0; i < _sides; i++)
            if (!_out.contains(i)) i,
      },
    );
  }

  /// Who won, or that it is a draw (also when nobody has a point).
  String _result() => switch (_winners) {
        [final winner] => _winnerOf(winner),
        _ => context.l10n.quizDraw,
      };

  List<int> get _winners {
    final best = _scores.fold(0, math.max);
    return [
      if (best > 0)
        for (var t = 0; t < _scores.length; t++)
          if (_scores[t] == best) t,
    ];
  }

  void _say(String text) {
    final scope = AppScope.of(context);
    if (!scope.preferences.soundOn) {
      return;
    }
    final language = speechLanguage(_language);
    unawaited(() async {
      await scope.speaker.stop();
      await scope.speaker.speak(text, language);
    }());
  }

  Future<void> _lights(QuizQuestion question) async {
    final l10n = context.l10n;
    final playback = AppScope.of(context).playback;
    playback.setSleepTimer(null);
    await playback.switchEffect(
        switch (question) {
          ColourQuestion(:final colour) => colour.effect(l10n.familyQuiz),
          _ => FamilyQuiz.studio(l10n.familyQuiz),
        },
        crossfade: PlaybackController.answer);
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    } else if (playback.status == PlaybackStatus.paused) {
      await playback.resume();
    }
  }

  void _start() {
    setState(() {
      _questions = FamilyQuiz.make(_pack, _random);
      _scores = List.filled(_sides, 0);
    });
    _show(0);
  }

  void _show(int index) {
    final questions = _questions!;
    _generation++;
    setState(() {
      _index = index;
      _buzzed = null;
      _answered = false;
      _out.clear();
    });
    _tellPhones();
    if (index >= questions.length) {
      unawaited(_finish());
      return;
    }
    final question = questions[index];
    // The colour shows first, then the question about it.
    unawaited(_lights(question));
    _say(FamilyQuizScreen.question(context.l10n, _language, question));
  }

  void _buzz(int team) {
    final questions = _questions;
    if (_buzzed != null ||
        _out.contains(team) ||
        questions == null ||
        _index >= questions.length) {
      return;
    }
    final colour = _colourOf(team);
    unawaited(HapticFeedback.heavyImpact());
    setState(() => _buzzed = team);
    AppScope.of(context).playback.flash(LightColor.fromHex(colour.hex),
        length: const Duration(milliseconds: 1200));
    _tellPhones();
    _say(_turnOf(team));
  }

  Future<void> _judge(bool right) async {
    final team = _buzzed;
    if (team == null || _answered) {
      return;
    }
    final l10n = context.l10n;
    if (right) {
      setState(() {
        _answered = true;
        _scores[team]++;
      });
      _tellPhones();
      _say(l10n.colourWordsRight);
      final generation = ++_generation;
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (mounted && generation == _generation) {
        _show(_index + 1);
      }
      return;
    }
    _say(l10n.colourWordsTryAgain);
    setState(() {
      _out.add(team);
      _buzzed = null;
    });
    _tellPhones();
  }

  Future<void> _finish() async {
    final l10n = context.l10n;
    final playback = AppScope.of(context).playback;
    final best = _scores.fold(0, math.max);
    if (best > 0) {
      AppScope.of(context).preferences.earnSticker('familyQuiz');
    }
    final winners = _winners;
    _say(_result());
    if (winners.length != 1) {
      await playback.switchEffect(FamilyQuiz.studio(l10n.familyQuiz));
      return;
    }
    final team = _colourOf(winners.single);
    await playback.switchEffect(FamilyQuiz.winner(l10n.familyQuiz, team),
        crossfade: PlaybackController.answer);
    if (playback.status == PlaybackStatus.idle) {
      await playback.start();
    }
  }

  @override
  void dispose() {
    _generation++;
    _phones
      ?..removeListener(_onPhones)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final questions = _questions;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.familyQuiz)),
      body: questions == null
          ? _phones == null && !_noWifi
              ? _setup(context)
              : _lobby(context)
          : _index >= questions.length
              ? _end(context)
              : _playing(context, questions[_index]),
    );
  }

  Widget _setup(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListView(
      padding: context.pageInsets(),
      children: [
        const FeatureBanner('familyQuiz'),
        Text(l10n.familyQuizDescription, style: theme.textTheme.bodyMedium),
        HealthNote(l10n.healthNoteFlashes, compact: true),
        const SizedBox(height: 16),
        Text(l10n.quizPack, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final pack in QuizPack.values)
              ChoiceChip(
                label: Text(switch (pack) {
                  QuizPack.little => l10n.quizPackLittle,
                  QuizPack.kids => l10n.quizPackKids,
                  QuizPack.family => l10n.quizPackFamily,
                }),
                selected: _pack == pack,
                onSelected: (_) => setState(() => _pack = pack),
              ),
          ],
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.phonelink_ring_outlined),
          title: Text(l10n.quizPhones),
          subtitle: Text(l10n.quizPhonesHint),
          value: _withPhones,
          onChanged: (value) => setState(() => _withPhones = value),
        ),
        if (!_withPhones) ...[
          const SizedBox(height: 16),
          Text(l10n.quizTeams, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var n = FamilyQuiz.minTeams; n <= FamilyQuiz.maxTeams; n++)
                ChoiceChip(
                  label: Text('$n'),
                  selected: _teams == n,
                  onSelected: (_) => setState(() => _teams = n),
                ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: _withPhones ? _openPhones : _start,
          icon: Icon(_withPhones ? Icons.qr_code_2 : Icons.quiz_outlined),
          label: Text(_withPhones ? l10n.next : l10n.quizStart),
        ),
      ],
    );
  }

  /// Where the players join: the code to scan, and who is in.
  Widget _lobby(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final phones = _phones;
    final link = _link;
    final players = phones?.players ?? const <QuizPlayer>[];
    return ListView(
      padding: context.pageInsets(),
      children: [
        if (phones == null || link == null) ...[
          Icon(Icons.wifi_off, size: 56, color: theme.colorScheme.tertiary),
          const SizedBox(height: 16),
          Text(l10n.quizNoWifi,
              textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          Center(
            child: FilledButton.icon(
              onPressed: _openPhones,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ),
        ] else ...[
          Text(l10n.quizLobby,
              textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          Center(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(Look.tileRadius),
              ),
              padding: const EdgeInsets.all(14),
              child: SizedBox.square(
                dimension: 220,
                child: QrImageView(
                  data: link.toString(),
                  size: 220,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            liveRegion: true,
            child: players.isEmpty
                ? Text(l10n.quizLobbyEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium)
                : Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final (i, player) in players.indexed)
                        InputChip(
                          avatar: CircleAvatar(
                              backgroundColor:
                                  LightColor.fromHex(player.colour.hex)
                                      .toColor()),
                          label: Text(player.isConnected
                              ? player.name
                              : l10n.quizPlayerAway(player.name)),
                          deleteButtonTooltipMessage:
                              l10n.quizRemovePlayer(player.name),
                          onDeleted: () => phones.remove(i),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: players.isEmpty ? null : _start,
            icon: const Icon(Icons.quiz_outlined),
            label: Text(l10n.quizStart),
          ),
        ],
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () {
              _closePhones();
              setState(() => _noWifi = false);
            },
            child: Text(l10n.cancel),
          ),
        ),
      ],
    );
  }

  Widget _scoreRow(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        for (var t = 0; t < _scores.length; t++)
          Chip(
            avatar: CircleAvatar(
                backgroundColor:
                    LightColor.fromHex(_colourOf(t).hex).toColor()),
            label: Text(
                switch (_phones) {
                  final phones? => '${phones.players[t].name}  ${_scores[t]}',
                  null => '${_scores[t]}',
                },
                style: theme.textTheme.titleMedium),
          ),
      ],
    );
  }

  Widget _playing(BuildContext context, QuizQuestion question) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final buzzed = _buzzed;
    final everyoneOut = _out.length == _sides;
    final players = _phones?.players;
    return ListView(
      padding: context.pageInsets(),
      children: [
        _scoreRow(context),
        const SizedBox(height: 8),
        Text(l10n.quizQuestionNumber(_index + 1, _questions!.length),
            textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        Announced(
          spoken: AppScope.of(context).preferences.soundOn,
          child: Text(FamilyQuizScreen.question(l10n, _language, question),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall),
        ),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: players == null ? 1.8 : 2.6,
          children: [
            for (var t = 0; t < _sides; t++)
              _Buzzer(
                colour: _colourOf(t),
                label: _turnOf(t),
                name: players?[t].name,
                lit: buzzed == t,
                enabled: buzzed == null && !_out.contains(t),
                onTap: () => _buzz(t),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (buzzed != null || everyoneOut)
          Text(
              l10n.quizAnswer(
                  FamilyQuizScreen.answer(l10n, _language, question)),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        if (buzzed != null)
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: Colors.green.shade800,
                      foregroundColor: Colors.white),
                  onPressed: () => _judge(true),
                  icon: const Icon(Icons.check),
                  label: Text(l10n.quizRight),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: theme.colorScheme.error),
                  onPressed: () => _judge(false),
                  icon: const Icon(Icons.close),
                  label: Text(l10n.quizWrong),
                ),
              ),
            ],
          )
        else
          Center(
            child: TextButton.icon(
              onPressed: () => _show(_index + 1),
              icon: const Icon(Icons.skip_next),
              label: Text(l10n.quizSkip),
            ),
          ),
      ],
    );
  }

  Widget _end(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListView(
      padding: context.pageInsets(),
      children: [
        const PageBanner(LightMotif.trophy, Look.party, tall: true),
        Announced(
          spoken: AppScope.of(context).preferences.soundOn,
          child: Text(
            _result(),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 16),
        _scoreRow(context),
        const SizedBox(height: 24),
        Center(
          child: FilledButton.icon(
            onPressed: () {
              setState(() => _questions = null);
              _tellPhones();
            },
            icon: const Icon(Icons.replay),
            label: Text(l10n.quizPlayAgain),
          ),
        ),
      ],
    );
  }
}

class _Buzzer extends StatelessWidget {
  const _Buzzer({
    required this.colour,
    required this.label,
    required this.lit,
    required this.enabled,
    required this.onTap,
    this.name,
  });

  final LearnColour colour;
  final String label;

  /// Written on it, for a player with their own phone.
  final String? name;
  final bool lit;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = LightColor.fromHex(colour.hex).toColor();
    // On a faded button the page shows through, and it is dark.
    final ink = enabled || lit ? inkOn(color) : Colors.white;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: Material(
        color: enabled || lit ? color : color.withValues(alpha: 0.25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
              color: lit ? Colors.white : Colors.transparent, width: 6),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: enabled ? onTap : null,
          child: Center(
            child: name == null
                ? Icon(lit ? Icons.campaign : Icons.touch_app_outlined,
                    size: 40, color: ink)
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name!,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: ink),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
