import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/app_text.dart';
import '../common/layout.dart';

/// The privacy policy, the same text as the one published for the stores
/// (docs/PRIVACY_POLICY.md goes in the app): readable without internet.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  static const asset = 'docs/PRIVACY_POLICY.md';

  /// The policy is written in English and in Italian, one after the
  /// other: [language]'s, or the English one.
  static String textFor(String document, String language) {
    final parts = document.split(RegExp(r'^---$', multiLine: true));
    return (language == 'it' && parts.length > 1 ? parts[1] : parts.first)
        .trim();
  }

  /// [text]'s paragraphs, headings and list items, their lines joined.
  static List<String> blocksOf(String text) => [
        for (final paragraph in text.split(RegExp(r'\n\s*\n')))
          for (final item in paragraph.trim().split(RegExp(r'\n(?=- )')))
            if (item.trim().isNotEmpty)
              item.trim().replaceAll(RegExp(r'\s*\n\s*'), ' '),
      ];

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  late final _document = rootBundle.loadString(PrivacyScreen.asset);

  static final _bold = RegExp(r'\*\*(.+?)\*\*');

  Widget _block(ThemeData theme, String block) {
    final heading = RegExp(r'^#+ ').firstMatch(block);
    if (heading != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(
            block.substring(heading.end),
            style: heading.end > 2
                ? theme.textTheme.titleLarge
                : theme.textTheme.headlineSmall,
          ),
        ),
      );
    }
    final item = block.startsWith('- ');
    final text = (item ? block.substring(2) : block).replaceAll('`', '');
    final spans = <TextSpan>[];
    var from = 0;
    for (final match in _bold.allMatches(text)) {
      spans
        ..add(TextSpan(text: text.substring(from, match.start)))
        ..add(TextSpan(
            text: match[1],
            style: const TextStyle(fontWeight: FontWeight.bold)));
      from = match.end;
    }
    spans.add(TextSpan(text: text.substring(from)));
    return Padding(
      padding: EdgeInsets.only(bottom: 12, left: item ? 12 : 0),
      child: Text.rich(TextSpan(children: [
        if (item) const TextSpan(text: '• '),
        ...spans,
      ])),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.privacyPolicy)),
      body: FutureBuilder(
        future: _document,
        builder: (context, snapshot) {
          final document = snapshot.data;
          if (document == null) {
            return const LinearProgressIndicator();
          }
          final blocks =
              PrivacyScreen.blocksOf(PrivacyScreen.textFor(document, language));
          return SelectionArea(
            child: ListView.builder(
              padding: context.pageInsets(),
              itemCount: blocks.length,
              itemBuilder: (_, i) => _block(theme, blocks[i]),
            ),
          );
        },
      ),
    );
  }
}
