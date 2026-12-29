import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_scope.dart';
import '../../core/phone_files.dart';
import '../../core/problems.dart';
import '../../core/speech/voice_recordings.dart';
import '../fun/surprises.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import '../library/preferences_controller.dart';
import 'backup_file.dart';

/// Everything LumiFX keeps, saved to a file of the user's and put back
/// from one: a new phone, or the app installed again.
class BackupScreen extends StatefulWidget {
  const BackupScreen({@visibleForTesting this.iterations, super.key});

  /// Fewer password rounds, for the tests.
  final int? iterations;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _password = TextEditingController();
  bool _hidden = true;
  bool _recordings = true;
  bool _busy = false;
  bool _tooShort = false;

  static const _shortest = 8;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  static void _delete(String path) {
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // Not there.
    }
  }

  Future<void> _save(Map<String, String> recordings) async {
    final password = _password.text;
    setState(
        () => _tooShort = password.isNotEmpty && password.length < _shortest);
    if (_tooShort) {
      return;
    }
    final scope = AppScope.of(context);
    final l10n = context.l10n;
    setState(() => _busy = true);
    String? path;
    var outcome = FileOutcome.failed;
    try {
      final now = scope.clock();
      final day = '${now.year}-${'${now.month}'.padLeft(2, '0')}-'
          '${'${now.day}'.padLeft(2, '0')}';
      final folder = await scope.files.workFolder();
      path = '${folder.path}/LumiFX $day.${BackupFile.extension}';
      await BackupFile.write(
        path,
        preferences: scope.preferences.exportAll(),
        recordings: _recordings ? recordings : const {},
        password: password.isEmpty ? null : password,
        made: now,
        iterations: widget.iterations ?? BackupFile.iterations,
      );
      outcome = await scope.files.save(path);
    } on Object catch (error) {
      noteProblem('Backup', error);
    } finally {
      if (path != null) {
        _delete(path);
      }
    }
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    switch (outcome) {
      case FileOutcome.done:
        _say(l10n.backupSaved);
      case FileOutcome.failed:
        _say(l10n.backupNotSaved);
      case FileOutcome.cancelled:
        break;
    }
  }

  Future<void> _restore() async {
    final scope = AppScope.of(context);
    final l10n = context.l10n;
    final voices = scope.voices ?? NoVoiceRecordings();
    setState(() => _busy = true);
    String? path;
    Directory? folder;
    String? said;
    try {
      path = await scope.files.open();
      if (path == null) {
        return;
      }
      String? password;
      if (await BackupFile.isSealed(path)) {
        if (!mounted) {
          return;
        }
        password = await showDialog<String>(
          context: context,
          builder: (_) => const _PasswordDialog(),
        );
        if (password == null) {
          return;
        }
      }
      folder = await voices.newFolder();
      final backup =
          await BackupFile.read(path, password: password, folder: folder?.path);
      // Read as the app would: what counts is what can be put back.
      final there = PreferencesController(
          store: InMemoryKeyValueStore()
            ..values[PreferencesController.storageKey] =
                jsonEncode(backup.preferences));
      await there.load();
      if (!mounted ||
          await showDialog<bool>(
                context: context,
                builder: (_) => _RestoreDialog(backup: backup, there: there),
              ) !=
              true) {
        return;
      }
      final before = _recordingKeys(scope.preferences);
      Future<void> rest() => scope.preferences.restoreAll(backup.preferences);
      if (backup.recordings + backup.photos > 0 && folder != null) {
        // All or nothing.
        await voices.replaceAll(folder, and: rest);
        folder = null;
      } else {
        await rest();
      }
      // A recording goes with its story, or its dream.
      for (final gone in before.difference(_recordingKeys(scope.preferences))) {
        await voices.deleteStory(gone);
      }
      said = l10n.backupRestored;
    } on BackupException catch (error) {
      said = switch (error.problem) {
        BackupProblem.notABackup => l10n.backupNotABackup,
        BackupProblem.newer => l10n.backupNewer,
        BackupProblem.wrongPassword => l10n.backupWrongPassword,
        BackupProblem.damaged => l10n.backupDamaged,
      };
    } on Object catch (error) {
      noteProblem('Backup', error);
      said = l10n.backupNotRead;
    } finally {
      if (path != null) {
        _delete(path);
      }
      try {
        await folder?.delete(recursive: true);
      } on FileSystemException {
        // Already gone.
      }
      if (mounted) {
        setState(() => _busy = false);
        if (said != null) {
          _say(said);
        }
      }
    }
  }

  static Set<String> _recordingKeys(PreferencesController preferences) => {
        for (final story in preferences.userStories) story.id,
        for (final id in preferences.surpriseCalendars)
          SurpriseCalendar.filesOf(id),
        for (final child in {'', for (final c in preferences.children) c.id})
          for (final dream in preferences.dreamsOf(child)) dream.recordingKey,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final voices = AppScope.of(context).voices ?? NoVoiceRecordings();
    // Left halfway, a restore could cross another one begun meanwhile.
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.backup)),
        body: ListenableBuilder(
          listenable: voices,
          builder: (context, _) {
            final recordings = voices.files;
            return ListView(
              padding: context.pageInsets(),
              children: [
                Text(l10n.backupDescription, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text(l10n.backupLeavesOut, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                if (recordings.isNotEmpty)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.backupRecordings),
                    subtitle: Text(l10n.backupRecordingsSize(
                        recordings.length, _megabytes(recordings.values))),
                    value: _recordings,
                    onChanged:
                        _busy ? null : (on) => setState(() => _recordings = on),
                  ),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _hidden,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: l10n.backupPassword,
                    helperText: l10n.backupPasswordHelp,
                    helperMaxLines: 5,
                    errorText:
                        _tooShort ? l10n.backupPasswordShort(_shortest) : null,
                    suffixIcon: _RevealButton(
                      hidden: _hidden,
                      onPressed: () => setState(() => _hidden = !_hidden),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  icon: const Icon(Icons.save_alt),
                  label: Text(l10n.backupSave),
                  onPressed: _busy ? null : () => _save(recordings),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.settings_backup_restore),
                  label: Text(l10n.backupRestore),
                  onPressed: _busy ? null : _restore,
                ),
                const SizedBox(height: 24),
                if (_busy) const LinearProgressIndicator(),
              ],
            );
          },
        ),
      ),
    );
  }

  static int _megabytes(Iterable<String> paths) {
    var bytes = 0;
    for (final path in paths) {
      try {
        bytes += File(path).lengthSync();
      } on FileSystemException {
        // Deleted meanwhile.
      }
    }
    return (bytes / (1024 * 1024)).ceil();
  }
}

class _RevealButton extends StatelessWidget {
  const _RevealButton({required this.hidden, required this.onPressed});

  final bool hidden;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: hidden
            ? context.l10n.backupPasswordShow
            : context.l10n.backupPasswordHide,
        icon: Icon(
            hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        onPressed: onPressed,
      );
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  bool _hidden = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.backupPasswordAsk),
      content: TextField(
        controller: _password,
        autofocus: true,
        obscureText: _hidden,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          suffixIcon: _RevealButton(
            hidden: _hidden,
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
        onSubmitted: (text) => Navigator.of(context).pop(text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_password.text),
          child: Text(l10n.backupOpen),
        ),
      ],
    );
  }
}

/// What the backup holds, before it takes the place of what is here.
class _RestoreDialog extends StatelessWidget {
  const _RestoreDialog({required this.backup, required this.there});

  final BackupContents backup;
  final PreferencesController there;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final day = DateFormat.yMMMMd(Localizations.localeOf(context).toString())
        .format(backup.made);
    var stars = there.starsOf('').length;
    for (final child in there.children) {
      if (child.id.isNotEmpty) {
        stars += there.starsOf(child.id).length;
      }
    }
    final made = there.userScenes.length +
        there.userStories.length +
        there.playlists.length;
    return AlertDialog(
      title: Text(l10n.backupRestoreTitle(day)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (icon, text) in [
              if (there.children.isNotEmpty)
                (
                  Icons.child_care,
                  [for (final c in there.children) c.name].join(', ')
                ),
              if (stars > 0) (Icons.star_outline, l10n.backupStars(stars)),
              if (made > 0) (Icons.auto_awesome, l10n.backupMade(made)),
              if (there.favorites.isNotEmpty)
                (
                  Icons.favorite_outline,
                  l10n.backupFavorites(there.favorites.length)
                ),
              if (backup.recordings > 0)
                (Icons.mic_none, l10n.backupVoices(backup.recordings)),
              if (backup.photos > 0)
                (Icons.photo_outlined, l10n.backupPhotos(backup.photos)),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: 12),
                    Expanded(child: Text(text)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(l10n.backupReplaces),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.backupRestoreConfirm),
        ),
      ],
    );
  }
}
