# LumiFX on the watch

An app for Wear OS and one for the Apple Watch, both with the same three
things: **Stop**, **Bedtime** and up to twelve **favourites** (the recent
effects when there are none). The phone keeps moving the lights; the watch
hands it a `lumifx://` link and says what came of it:

- **Done**: LumiFX was open on the phone, or playing with the screen off.
- **Open LumiFX on your phone**: it was asleep. Neither system lets an app
  play from the background, so the phone does it when it is opened (Android
  opens it by itself if the phone is unlocked; on the iPhone within two
  minutes).
- **Out of reach**: the phone is away or has no LumiFX.

## Wear OS

`wear/` is a Gradle build of its own (Compose for Wear OS), so
`flutter build` does not know it. Build it after a Flutter build, which
sets Gradle up:

```sh
flutter build apk --release
android/gradlew -p wear assembleRelease     # an APK to try
android/gradlew -p wear testDebugUnitTest   # its tests
```

(`ANDROID_HOME` must be set, or `sdk.dir` in `wear/local.properties`.)
With `LUMIFX_SCREENSHOTS=1` the tests also write the screens, for Google
Play, in `wear/build/screenshots/`. To try it on a watch, install both the
phone's app and the watch's, signed with the same key: the two only talk to
each other then. The APK from CI is in the `wear-release` artifact.

- The phone's side is `Watch.kt`: the favourites go to the watch as a data
  item whenever they change, `WatchService` answers its requests. It works
  through Google Play services on the phone.
- Same application id as the phone's app; its version code is a million
  higher, because the two share one list in Play.

**Publishing it.** Play Console › Test and release › Setup › Advanced
settings › Form factors: add **Wear OS** and accept its terms. Upload
`lumifx-wear-release.aab` (attached to every GitHub Release) to the
**Wear OS** internal testing track, with a screenshot of the watch, then
promote it. The release workflow uploads only the phone's bundle.

Without the app, Wear OS still shows the phone's notification of the effect
playing, with Stop, Next favourite and Bedtime (`PlaybackService`,
`_backgroundAction` in `app.dart`).

## Apple Watch

The app is `ios/LumiFXWatch/` (SwiftUI, watchOS 9 and later); the iPhone's
side is `WatchBridge` in `AppDelegate.swift`. It is not in the committed
Xcode project, because a release could not be signed without its profile.
`tool/add_ios_targets.rb` adds it; CI does so at every iOS build, so it is
known to compile.

**Putting it in the releases** (needs the Apple account, not a Mac):

1. Apple Developer › Identifiers: an App ID `com.lumifx.lumifx.watchkitapp`,
   without capabilities.
2. Profiles: an *App Store* profile for it, with the same distribution
   certificate as the app's.
3. Add it to the repository secrets as `IOS_WATCH_PROVISIONING_PROFILE_BASE64`
   (`base64 < watch.mobileprovision | tr -d '\n'`). The next tagged release
   has the watch app inside: whoever has an Apple Watch gets it with the
   iPhone's.
4. App Store Connect asks for Apple Watch screenshots from then on.

**Trying it from a Mac:** `gem install xcodeproj`, then
`ruby tool/add_ios_targets.rb watch`, open `ios/Runner.xcworkspace`, choose
your team for LumiFXWatch and run it. Do not commit the changed project.

Without the app: the Siri phrases ("Bedtime in LumiFX") work from the watch,
and the Live Activity shows in the Smart Stack on watchOS 11 once the widget
is in the build (`docs/IOS_WIDGET.md`).
