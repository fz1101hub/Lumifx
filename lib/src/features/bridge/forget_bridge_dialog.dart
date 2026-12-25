import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/hue/hue_bridge_client.dart';
import '../common/app_text.dart';
import '../effects/playback_controller.dart';
import 'bridge_controller.dart';

/// Asks before forgetting the bridge, then forgets it. Returns true when it
/// was forgotten.
Future<bool> confirmForgetBridge(
  BuildContext context,
  BridgeController bridge,
) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.forgetBridgeQuestion),
      content: Text(l10n.forgetBridgeDescription),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.forget),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return false;
  }
  // The lamps go back as they were while the bridge still listens; one
  // that no longer answers is not waited for long.
  final AppScope(:playback, :preferences) = AppScope.of(context);
  if (playback.status != PlaybackStatus.idle) {
    await playback.stop().timeout(const Duration(seconds: 3), onTimeout: () {});
  }
  // Nor is this phone at home for a bridge it no longer knows.
  if (preferences.homeAway case final homeAway?
      when homeAway.bridgeId == null ||
          homeAway.bridgeId == bridge.credentials?.bridge.id) {
    try {
      await bridge.client
          ?.deletePresenceSensor(homeAway.sensorId)
          .timeout(const Duration(seconds: 3));
    } on Object {
      // The bridge is gone: so is the sensor, as far as we can tell.
    }
    await preferences.setHomeAway(null);
  }
  await bridge.forget();
  return true;
}

/// Uses the other bridge [bridgeId] instead; an effect playing on this
/// one stops first, so nothing is left running on the old lights.
Future<void> switchBridge(
  BuildContext context,
  BridgeController bridge,
  String bridgeId,
) async {
  final playback = AppScope.of(context).playback;
  if (playback.status != PlaybackStatus.idle) {
    await playback.stop();
  }
  await bridge.switchTo(bridgeId);
}
