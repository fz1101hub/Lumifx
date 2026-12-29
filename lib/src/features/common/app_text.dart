import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../../core/effects/effect.dart';
import '../../core/hue/entertainment/dtls/dtls_client.dart';
import '../../core/hue/hue_exceptions.dart';
import '../../core/lamps/ble_radio.dart';
import '../../core/lamps/lamp.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../bridge/bridge_controller.dart';
import '../effects/playback_controller.dart';

export '../../../l10n/generated/app_localizations.dart';

extension AppL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

String describeBridgeProblem(AppLocalizations l10n, BridgeProblem problem) =>
    switch (problem) {
      BridgeProblem.storageUnavailable => l10n.bridgeProblemStorageUnavailable,
      BridgeProblem.storageWriteFailed => l10n.bridgeProblemStorageWriteFailed,
      BridgeProblem.linkButtonTimeout => l10n.bridgeProblemLinkButtonTimeout,
      BridgeProblem.unauthorized => l10n.bridgeProblemUnauthorized,
      BridgeProblem.unreachable => l10n.bridgeProblemUnreachable,
      BridgeProblem.certificateMismatch =>
        l10n.bridgeProblemCertificateMismatch,
      BridgeProblem.unsupportedBridge => l10n.bridgeProblemUnsupportedBridge,
      BridgeProblem.bridgeBusy => l10n.bridgeProblemBusy,
      BridgeProblem.other => l10n.bridgeProblemOther,
    };

/// Why an action on the bridge failed, as a sentence. Errors the app knows
/// are translated; anything else falls back to the bridge's own words.
String describeError(AppLocalizations l10n, Object error) => switch (error) {
      UnsupportedBridgeException() => l10n.bridgeProblemUnsupportedBridge,
      CertificateMismatchException() => l10n.bridgeProblemCertificateMismatch,
      UnauthorizedException() => l10n.bridgeProblemUnauthorized,
      BridgeBusyException() => l10n.bridgeProblemBusy,
      StreamingKeyMissingException() => l10n.errorStreamingNeedsPairing,
      EmptyEntertainmentAreaException() => l10n.errorAreaNoLights,
      EntertainmentStoppedException() => l10n.errorStreamTakenOver,
      EntertainmentInUseException() => l10n.errorAreaInUse,
      HueException(:final message) => message,
      DtlsException(:final failure) => switch (failure) {
          DtlsFailure.connectionLost => l10n.errorStreamingConnectionLost,
          DtlsFailure.noAnswer => l10n.errorStreamingNoAnswer,
          DtlsFailure.keyRejected => l10n.errorStreamingKeyRejected,
          DtlsFailure.verificationFailed => l10n.errorStreamingVerification,
          DtlsFailure.rejected => l10n.errorStreamingRejected,
          DtlsFailure.endedByBridge => l10n.errorStreamingEndedByBridge,
          DtlsFailure.closed ||
          DtlsFailure.protocol =>
            l10n.errorStreamingProtocol,
        },
      SocketException() ||
      TimeoutException() ||
      HttpException() ||
      http.ClientException() =>
        l10n.errorNoResponse,
      _ => l10n.errorGeneric,
    };

/// Why no Hue lamp with Bluetooth can be reached, or found.
String describeBluetooth(AppLocalizations l10n, BleState state) =>
    switch (state) {
      BleState.ready => l10n.hueBluetoothNone,
      BleState.off => l10n.hueBluetoothOff,
      BleState.refused => l10n.hueBluetoothRefused,
      BleState.unlocated => l10n.hueBluetoothUnlocated,
      BleState.blind => l10n.hueBluetoothBlind,
      BleState.missing => l10n.hueBluetoothMissing,
    };

String describePlaybackNotice(AppLocalizations l10n, PlaybackNotice notice) =>
    switch (notice.kind) {
      PlaybackNoticeKind.bridgeUnreachable => notice.problem == null
          ? l10n.noticeBridgeUnreachable
          : describeBridgeProblem(l10n, notice.problem!),
      PlaybackNoticeKind.awayFromHome => l10n.noticeAwayFromHome,
      PlaybackNoticeKind.onOffOnlyLights =>
        l10n.noticeOnOffOnlyLights(notice.name ?? ''),
      PlaybackNoticeKind.targetGone => l10n.noticeTargetGone,
      PlaybackNoticeKind.lampsSilent => l10n.noticeLampsSilent,
      PlaybackNoticeKind.bluetoothClosed => switch (notice.error) {
          BluetoothClosed(:final state) => describeBluetooth(l10n, state),
          _ => l10n.noticeLampsSilent,
        },
      PlaybackNoticeKind.startFailed =>
        l10n.noticeCouldNotStart(describeError(l10n, notice.error ?? '')),
      PlaybackNoticeKind.microphoneDenied => l10n.noticeMicrophoneDenied,
      PlaybackNoticeKind.microphoneFailed => l10n.noticeMicrophoneFailed,
      PlaybackNoticeKind.cameraDenied => l10n.noticeCameraDenied,
      PlaybackNoticeKind.cameraFailed => l10n.noticeCameraFailed,
      PlaybackNoticeKind.microphoneStopped => l10n.noticeMicrophoneStopped,
      PlaybackNoticeKind.phoneAudioDenied => l10n.noticePhoneAudioDenied,
      PlaybackNoticeKind.phoneAudioFailed => l10n.noticePhoneAudioFailed,
      PlaybackNoticeKind.phoneAudioStopped => l10n.noticePhoneAudioStopped,
      PlaybackNoticeKind.phoneAudioBlocked => l10n.noticePhoneAudioBlocked,
      PlaybackNoticeKind.streamEnded => switch (notice.error) {
          HueException() ||
          DtlsException() =>
            describeError(l10n, notice.error!),
          _ => l10n.noticeStreamingStopped,
        },
      PlaybackNoticeKind.sleepTimerDone => l10n.noticeSleepTimerDone,
      PlaybackNoticeKind.finished => l10n.noticeFinished(notice.name ?? ''),
    };

String describeSlot(AppLocalizations l10n, SlotLabel label) => switch (label) {
      NamedSlot(:final name) => name,
      PreviewLamp(:final number) => l10n.lamp(number),
      UnnamedChannel(:final id) => l10n.channel(id),
    };

/// Translated names and descriptions of the built-in effects. The effect
/// definitions keep their English text as the fallback.
extension EffectText on AppLocalizations {
  String effectName(LightingEffect effect) => switch (effect.id) {
        'fireplace' => effectNameFireplace,
        'world_aurora' => effectNameWorldAurora,
        'world_cherry' => effectNameWorldCherry,
        'world_sahara' => effectNameWorldSahara,
        'world_amazon' => effectNameWorldAmazon,
        'cinderella' => effectNameCinderella,
        'three_little_pigs' => effectNameThreeLittlePigs,
        'jack_and_the_beanstalk' => effectNameJackAndTheBeanstalk,
        'lighthouse_keeper' => effectNameLighthouseKeeper,
        'sleepy_train' => effectNameSleepyTrain,
        'counting_sheep' => effectNameCountingSheep,
        'rocket_to_the_moon' => effectNameRocketToTheMoon,
        'toy_box' => effectNameToyBox,
        'world_savanna' => effectNameWorldSavanna,
        'world_stromboli' => effectNameWorldStromboli,
        'candlelit_dinner' => effectNameCandlelitDinner,
        'game_night' => effectNameGameNight,
        'reading_light' => effectNameReadingLight,
        'aperitivo' => effectNameAperitivo,
        'guests_arriving' => effectNameGuestsArriving,
        'ocean' => effectNameOcean,
        'aurora' => effectNameAurora,
        'sunset' => effectNameSunset,
        'goodnight_glow' => effectNameGoodnightGlow,
        'thunderstorm' => effectNameThunderstorm,
        'disco' => effectNameDisco,
        'emerald_trickster' => effectNameEmeraldTrickster,
        'sleeping_dragon' => effectNameSleepingDragon,
        'mischievous_ghost' => effectNameMischievousGhost,
        'haunted_manor' => effectNameHauntedManor,
        'enchanted_fairy' => effectNameEnchantedFairy,
        'goblin_mine' => effectNameGoblinMine,
        'christmas_elves' => effectNameChristmasElves,
        'hidden_treasure' => effectNameHiddenTreasure,
        'krakens_cove' => effectNameKrakensCove,
        'meteor_shower' => effectNameMeteorShower,
        'dinosaur_valley' => effectNameDinosaurValley,
        'deep_sea_glow' => effectNameDeepSeaGlow,
        LightingEffect.songEffectId => effectNameFollowSong,
        'beat_pulse' => effectNameBeatPulse,
        'party_chase' => effectNamePartyChase,
        'spectrum' => effectNameSpectrum,
        'mood_glow' => effectNameMoodGlow,
        'tv_sync' => effectNameTvSync,
        'pumpkin_patch' => effectNamePumpkinPatch,
        'witches_cauldron' => effectNameWitchesCauldron,
        'vampires_castle' => effectNameVampiresCastle,
        'trick_or_treat' => effectNameTrickOrTreat,
        'santas_workshop' => effectNameSantasWorkshop,
        'silent_snowfall' => effectNameSilentSnowfall,
        'candlelight_carol' => effectNameCandlelightCarol,
        'new_year_countdown' => effectNameNewYearCountdown,
        'valentines_glow' => effectNameValentinesGlow,
        'carnival_parade' => effectNameCarnivalParade,
        'easter_egg_hunt' => effectNameEasterEggHunt,
        'festival_of_lights' => effectNameFestivalOfLights,
        'eight_little_lights' => effectNameEightLittleLights,
        'lunar_new_year' => effectNameLunarNewYear,
        'show_mountain_king' => effectNameShowMountainKing,
        'show_can_can' => effectNameShowCanCan,
        'show_william_tell' => effectNameShowWilliamTell,
        'show_spring' => effectNameShowSpring,
        'show_ode_to_joy' => effectNameShowOdeToJoy,
        'show_blue_danube' => effectNameShowBlueDanube,
        'show_bumblebee' => effectNameShowBumblebee,
        'show_canon_in_d' => effectNameShowCanonInD,
        'show_gymnopedie' => effectNameShowGymnopedie,
        'show_neon' => effectNameShowNeon,
        'show_happy_birthday' => effectNameShowHappyBirthday,
        'show_radetzky_march' => effectNameShowRadetzkyMarch,
        'show_carol_of_the_bells' => effectNameShowCarolOfTheBells,
        'show_sugar_plum_fairy' => effectNameShowSugarPlumFairy,
        'show_russian_dance' => effectNameShowRussianDance,
        'show_toccata' => effectNameShowToccata,
        _ => effect.name,
      };

  String effectDescription(LightingEffect effect) => switch (effect.id) {
        'fireplace' => effectDescriptionFireplace,
        'world_aurora' => effectDescriptionWorldAurora,
        'world_cherry' => effectDescriptionWorldCherry,
        'world_sahara' => effectDescriptionWorldSahara,
        'world_amazon' => effectDescriptionWorldAmazon,
        'cinderella' => effectDescriptionCinderella,
        'three_little_pigs' => effectDescriptionThreeLittlePigs,
        'jack_and_the_beanstalk' => effectDescriptionJackAndTheBeanstalk,
        'lighthouse_keeper' => effectDescriptionLighthouseKeeper,
        'sleepy_train' => effectDescriptionSleepyTrain,
        'counting_sheep' => effectDescriptionCountingSheep,
        'rocket_to_the_moon' => effectDescriptionRocketToTheMoon,
        'toy_box' => effectDescriptionToyBox,
        'world_savanna' => effectDescriptionWorldSavanna,
        'world_stromboli' => effectDescriptionWorldStromboli,
        'candlelit_dinner' => effectDescriptionCandlelitDinner,
        'game_night' => effectDescriptionGameNight,
        'reading_light' => effectDescriptionReadingLight,
        'aperitivo' => effectDescriptionAperitivo,
        'guests_arriving' => effectDescriptionGuestsArriving,
        'ocean' => effectDescriptionOcean,
        'aurora' => effectDescriptionAurora,
        'sunset' => effectDescriptionSunset,
        'goodnight_glow' => effectDescriptionGoodnightGlow,
        'thunderstorm' => effectDescriptionThunderstorm,
        'disco' => effectDescriptionDisco,
        'emerald_trickster' => effectDescriptionEmeraldTrickster,
        'sleeping_dragon' => effectDescriptionSleepingDragon,
        'mischievous_ghost' => effectDescriptionMischievousGhost,
        'haunted_manor' => effectDescriptionHauntedManor,
        'enchanted_fairy' => effectDescriptionEnchantedFairy,
        'goblin_mine' => effectDescriptionGoblinMine,
        'christmas_elves' => effectDescriptionChristmasElves,
        'hidden_treasure' => effectDescriptionHiddenTreasure,
        'krakens_cove' => effectDescriptionKrakensCove,
        'meteor_shower' => effectDescriptionMeteorShower,
        'dinosaur_valley' => effectDescriptionDinosaurValley,
        'deep_sea_glow' => effectDescriptionDeepSeaGlow,
        LightingEffect.songEffectId => effectDescriptionFollowSong,
        'beat_pulse' => effectDescriptionBeatPulse,
        'party_chase' => effectDescriptionPartyChase,
        'spectrum' => effectDescriptionSpectrum,
        'mood_glow' => effectDescriptionMoodGlow,
        'tv_sync' => effectDescriptionTvSync,
        'pumpkin_patch' => effectDescriptionPumpkinPatch,
        'witches_cauldron' => effectDescriptionWitchesCauldron,
        'vampires_castle' => effectDescriptionVampiresCastle,
        'trick_or_treat' => effectDescriptionTrickOrTreat,
        'santas_workshop' => effectDescriptionSantasWorkshop,
        'silent_snowfall' => effectDescriptionSilentSnowfall,
        'candlelight_carol' => effectDescriptionCandlelightCarol,
        'new_year_countdown' => effectDescriptionNewYearCountdown,
        'valentines_glow' => effectDescriptionValentinesGlow,
        'carnival_parade' => effectDescriptionCarnivalParade,
        'easter_egg_hunt' => effectDescriptionEasterEggHunt,
        'festival_of_lights' => effectDescriptionFestivalOfLights,
        'eight_little_lights' => effectDescriptionEightLittleLights,
        'lunar_new_year' => effectDescriptionLunarNewYear,
        'show_mountain_king' => effectDescriptionShowMountainKing,
        'show_can_can' => effectDescriptionShowCanCan,
        'show_william_tell' => effectDescriptionShowWilliamTell,
        'show_spring' => effectDescriptionShowSpring,
        'show_ode_to_joy' => effectDescriptionShowOdeToJoy,
        'show_blue_danube' => effectDescriptionShowBlueDanube,
        'show_bumblebee' => effectDescriptionShowBumblebee,
        'show_canon_in_d' => effectDescriptionShowCanonInD,
        'show_gymnopedie' => effectDescriptionShowGymnopedie,
        'show_neon' => effectDescriptionShowNeon,
        'show_happy_birthday' => effectDescriptionShowHappyBirthday,
        'show_radetzky_march' => effectDescriptionShowRadetzkyMarch,
        'show_carol_of_the_bells' => effectDescriptionShowCarolOfTheBells,
        'show_sugar_plum_fairy' => effectDescriptionShowSugarPlumFairy,
        'show_russian_dance' => effectDescriptionShowRussianDance,
        'show_toccata' => effectDescriptionShowToccata,
        _ => effect.description,
      };

  String variantName(EffectVariant variant) => switch (variant.id) {
        'blue_flame' => variantBlueFlame,
        'emerald_embers' => variantEmeraldEmbers,
        'lagoon' => variantLagoon,
        'deep_purple' => variantDeepPurple,
        'rose_gold' => variantRoseGold,
        'ice' => variantIce,
        'desert' => variantDesert,
        'lavender' => variantLavender,
        'sea_storm' => variantSeaStorm,
        'sand_storm' => variantSandStorm,
        'neon' => variantNeon,
        'pastel' => variantPastel,
        _ => variant.name,
      };

  String? collectionName(LightingEffect effect) => switch (effect.collection) {
        null => null,
        'Relax' => collectionRelax,
        'Occasions' => collectionOccasions,
        'Around the world' => collectionAroundTheWorld,
        'Classic Tales' => collectionClassicTales,
        'Sweet Dreams' => collectionSweetDreams,
        'Nature' => collectionNature,
        'Party' => collectionParty,
        'Magic & Fantasy' => collectionMagicFantasy,
        'Haunted' => collectionHaunted,
        'Halloween' => collectionHalloween,
        'Christmas Stories' => collectionChristmas,
        'Adventure' => collectionAdventure,
        'Pirates' => collectionPirates,
        'Space Adventures' => collectionSpace,
        'Dinosaurs' => collectionDinosaurs,
        'Underwater' => collectionUnderwater,
        'Music Sync' => collectionMusicSync,
        'New Year' => collectionNewYear,
        'Valentine' => collectionValentine,
        'Carnival' => collectionCarnival,
        'Easter' => collectionEaster,
        'Diwali' => collectionDiwali,
        'Hanukkah' => collectionHanukkah,
        'Lunar New Year' => collectionLunarNewYear,
        'Classics' => collectionClassics,
        'Christmas Shows' => collectionChristmasShows,
        final other => other,
      };
}
