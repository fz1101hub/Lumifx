import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../common/app_text.dart';
import '../common/layout.dart';
import 'remote_access.dart';

/// Reaching the bridge from anywhere, with the user's Hue account.
class RemoteScreen extends StatelessWidget {
  const RemoteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bridge = AppScope.of(context).bridge;
    final remote = bridge.remote;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.remoteControl)),
      body: remote == null
          ? const SizedBox.shrink()
          : ListenableBuilder(
              listenable: Listenable.merge([bridge, remote]),
              builder: (context, _) {
                final id = bridge.credentials?.bridge.id;
                final connected = remote.reaches(id);
                return ListView(
                  padding: context.pageInsets(),
                  children: [
                    Text(l10n.remoteDescription,
                        style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 16),
                    for (final (icon, text) in [
                      (Icons.lightbulb_outline, l10n.remoteWhat),
                      (Icons.auto_awesome_outlined, l10n.remoteWhatNot),
                      (Icons.privacy_tip_outlined, l10n.remotePrivacy),
                    ])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(icon),
                        title: Text(text, style: theme.textTheme.bodyMedium),
                      ),
                    const SizedBox(height: 16),
                    if (remote.problem case final problem?) ...[
                      Card(
                        color: theme.colorScheme.errorContainer,
                        child: ListTile(
                          leading: const Icon(Icons.error_outline),
                          title: Text(switch (problem) {
                            RemoteProblem.noBrowser => l10n.remoteNoBrowser,
                            RemoteProblem.refused => l10n.remoteRefused,
                            RemoteProblem.otherBridge => l10n.remoteOtherBridge,
                            RemoteProblem.failed => l10n.remoteFailed,
                            RemoteProblem.ended => l10n.remoteEnded,
                            RemoteProblem.notErased => l10n.remoteNotErased,
                          }),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (id == null)
                      Text(l10n.noBridgeConnected)
                    else
                      ..._actions(context, remote, id, connected),
                  ],
                );
              },
            ),
    );
  }

  List<Widget> _actions(
      BuildContext context, RemoteAccess remote, String id, bool connected) {
    final l10n = context.l10n;
    final bridge = AppScope.of(context).bridge;
    switch (remote.step) {
      case RemoteStep.signingIn:
        return [
          Text(l10n.remoteSigningIn, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: remote.cancel, child: Text(l10n.cancel)),
        ];
      case RemoteStep.finishing:
        return [
          const LinearProgressIndicator(),
          const SizedBox(height: 16),
          Text(l10n.remoteFinishing, textAlign: TextAlign.center),
        ];
      case RemoteStep.idle:
        return [
          if (connected) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(l10n.remoteConnected),
                subtitle: bridge.isAway ? Text(l10n.remoteNow) : null,
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (!connected || remote.problem == RemoteProblem.ended)
            FilledButton.icon(
              onPressed: () => remote.connect(id),
              icon: const Icon(Icons.open_in_new),
              label: Text(l10n.remoteConnect),
            ),
          if (connected) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => bridge.disconnectRemote(id),
              icon: const Icon(Icons.link_off),
              label: Text(l10n.remoteDisconnect),
            ),
            const SizedBox(height: 8),
            Text(l10n.remoteDisconnectNote,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ];
    }
  }
}
