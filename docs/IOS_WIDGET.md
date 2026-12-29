# iOS home-screen widget: the last step (your Apple account)

The Android widget is complete. On iOS everything is ready except what only
your Apple developer account can give: an **App Group** shared by the app
and the widget, and a provisioning profile for the widget. No Mac is needed.

What already exists:

- `ios/LumiFXWidget/LumiFXWidget.swift` and `Info.plist`: the widget
  (medium size, up to four favourites, a tap plays the effect through a
  `lumifx://` link). The extension's `@main` is the widget bundle
  `LumiFXWidgets`: the favourites widget, the countdown and, from iOS
  16.1, the Live Activity.
- `ios/LumiFXWidget/CountdownWidget.swift`: the sleeps to the next day in
  "How many sleeps?", with its picture (small and medium, and from iOS 16
  on the lock screen). It counts by itself: one entry per midnight.
- `ios/LumiFXWidget/PlayingLiveActivity.swift`: the effect playing on
  the lock screen and in the Dynamic Island, with its room, colours and
  a Stop (a `lumifx://app/stop` link).
- `ios/Runner/AppDelegate.swift`: the app writes the widget's content to
  the group `group.com.lumifx.lumifx` and reloads the widgets whenever the
  favourites or the days waited for change, and starts, updates and ends the Live Activity
  (`LiveActivityBridge`; `NSSupportsLiveActivities` is in the app's
  `Info.plist`).

## Steps (about 15 minutes, in a browser)

On Apple Developer › Certificates, Identifiers & Profiles:

1. **Identifiers › App Groups**: create `group.com.lumifx.lumifx`.
2. **Identifiers › App IDs**: on `com.lumifx.lumifx` tick **App Groups** and
   choose that group. Create `com.lumifx.lumifx.LumiFXWidget`, with the same
   capability and group.
3. **Profiles**: make the app's *App Store* profile again (the change above
   ends the old one) and one for the widget, both with the distribution
   certificate you have.
4. In the repository secrets, replace `IOS_PROVISIONING_PROFILE_BASE64` and
   add `IOS_WIDGET_PROVISIONING_PROFILE_BASE64`
   (`base64 < widget.mobileprovision | tr -d '\n'`).

The next tagged release has the widget in it: `release.yml` adds the target
to the Xcode project with `tool/add_ios_targets.rb` and signs it. Without
the secret it leaves it out and releases work as before. CI adds it at every
iOS build, so it is known to compile.

To try it from a Mac: `gem install xcodeproj`, then
`ruby tool/add_ios_targets.rb widget`, open `ios/Runner.xcworkspace`, choose
your team for Runner and LumiFXWidget, run on a device, and add the widget
from the home screen (long press › + › LumiFX). Do not commit the changed
project.

## Lock screen (Live Activity)

Live Activities need iOS 16.1 on the phone. The extension's deployment
target is iOS 15: `PlayingLiveActivity` is marked for 16.1 and the bundle
adds it only there. No capability or App ID change is needed:
the app updates the activity itself, without push.

To test: on an iPhone with iOS 16.1 or later, with "Keep playing with
the screen off" on in LumiFX's Settings, play an effect on a room and
lock the phone. The lock screen shows the effect, the room, its colours
and Stop; on an iPhone with a Dynamic Island it sits there too (long
press to expand). Stop opens LumiFX, which stops and puts the lights
back. Effects without sounds stop when the phone locks, and the activity
goes with them; one with sounds, or a lullaby, keeps playing.

## When it ships

Nothing promises the widget or the lock screen today, because no build
draws them. Once the extension is in the build, say it again in:

- `docs/STORE_LISTING.md`: "Every day" and "What's new" in each language,
  and keep the Live Activities paragraph of the review notes;
- the countdown page: offer it there with a line on how to add it (Android
  has a button, `HomeWidgets.canPin`);
- `docs/PRIVACY_POLICY.md` (both languages): the effect's name, its room,
  its colours and a Stop button are visible on the locked iPhone, and
  nothing is sent anywhere to show them;
- the text under "Keep playing with the screen off"
  (`keepPlayingScreenOffIos`) in the eight languages, and `README.md`.
