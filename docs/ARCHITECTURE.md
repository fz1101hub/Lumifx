# LumiFX architecture

## Principles

LumiFX is cross-platform by default. Shared product behavior, effect definitions and most Hue integration logic live in Dart. Native Swift or Kotlin code is reserved for capabilities that genuinely require platform-specific APIs.

## Product layers

### UI

Flutter screens for onboarding, bridge setup, rooms, zones, effect discovery, playback, favorites and settings.

### Hue domain

A platform-independent domain layer will model bridges, rooms, zones, lights, capabilities and entertainment areas.

### Hue transport

The first implementation will target the local Hue API for discovery, pairing and normal light control. High-frequency effects will use a dedicated streaming transport when implemented.

### Effect engine

Effects are data-driven timelines rather than hard-coded screens.

Three top-level effect kinds are planned:

- **Scene**: continuous ambience.
- **Story**: narrative sequence with timed and randomized events.
- **Interactive**: effect responding to live triggers such as audio or user actions.

The engine should eventually support:

- palettes and gradients
- brightness envelopes
- per-light targeting
- spatial movement
- deterministic and seeded randomness
- looping sections
- surprise events
- audio cues
- interactive triggers

## Implementation notes

### Look (`lib/src/features/common/look.dart`, `light_art.dart`, `cover.dart`)

The app looks like a room lit by its lamps: night blue all around, one
warm accent (the light of a lamp) for what can be tapped or is on, and,
for the rest of the colour, the effects themselves.

- `Look` holds the colours, the radii and the whole `ThemeData`. Screens
  take colours and text styles from the theme; only what stands for a
  real light (a game's colours, a lamp's frame) has its own. `LitPages`
  puts the same background, with a glow from above, under every page:
  scaffolds are transparent. A page with a pinned `SliverAppBar` gives it
  (and the scaffold) `Look.night`, or its content would show through.
- Gabarito for titles, Figtree for text, both under the SIL Open Font
  License: the files and their licences are in `assets/fonts`, and
  `registerFontLicences` adds them to the licence page. They cover the
  seven European languages; Japanese falls back to the phone's font.
- `LightArt` is the picture of an effect: a `LightMotif` (a forest, a
  castle, a wall, a stage…) painted by code and lit with the effect's
  own colours (`lightsOf` picks them from its palette: no dark ones, no
  two alike). A built-in effect gets its motif in `LightMotif._ofEffect`;
  one without an entry, or made by the user, gets one for its kind. A
  picture is always the same for the same effect (its seed is the id) and
  is decoration for screen readers. `EffectCover`, `EffectThumb`,
  `PictureTile` and `PageBanner` put it on tiles, rows and pages.
- The parties and the games have pictures of their own (the motifs of
  `light_art_play.dart`): `featureArt` gives one to each by the id of its
  feature, for the "Parties and games" tiles, the top of its page
  (`FeatureBanner`) and kids mode, and `LightMotif._ofPlay` gives the
  same one to what it plays, for the mini-player. A new game needs an
  entry in both; `occasion_art_test.dart` tells when the first is missing.
- Some pages are a scene rather than a page with a picture: the advent
  calendar is a house with 24 windows (`advent_art.dart`), the birthday a
  cake whose candles light up with the lamps (`birthday_stage.dart`), the
  moon a sky over the roofs. A countdown gets its picture from the words
  in its name (`countdownArt`). `LiveStage` is a picture with the lamps of
  the room before it. What moves in them follows the player's frames and
  its position, never a ticker of its own: it stops when the lights do,
  and tests can wait for it.
- In the player the lamps stand before the picture: `LampRowPainter`
  lights the wall and the floor with the very frames sent to the lamps.
- `HomeSky` paints the sky over the home for the hour, a quarter at a
  time; the greeting follows the same clock.
- `test/features/look_test.dart` checks that every text of the theme has
  a contrast of at least 4.5 on its background, and that every effect's
  picture is lit at every size.

### Hue integration (`lib/src/core/hue`)

- **Discovery** combines native Bonjour/NSD (`_hue._tcp`, via the `nsd`
  plugin so iOS does not need the multicast entitlement) with the
  `discovery.meethue.com` endpoint. Manual IP entry is verified through the
  unauthenticated `/api/0/config`.
- **Pairing** polls `POST /api` with `generateclientkey: true` until the link
  button is pressed. The application key and the Entertainment client key
  are stored with `flutter_secure_storage`.
- **TLS**: the bridge certificate is not trusted by the OS. LumiFX accepts it
  only for the bridge's host, only if its CN is the bridge id, and pins its
  SHA-256 fingerprint at pairing time.
- **CLIP API v2** is used for lights, rooms, zones and `grouped_light`. Rooms
  list devices, so they are resolved to lights through each light's owner.

`fetchHome` also reads the `scene` resource, so Rooms & zones can recall
the scenes made in the Hue app (`PUT scene/{id}` with `recall: active`).

### Effect engine (`lib/src/core/effects/engine`)

- `EffectRenderer` turns a timeline into one `LightFrame` per slot as a pure
  function of `(effect, slotCount, seed, time)`. Slots are abstract, spatially
  ordered positions; the player maps them to the selected room's lights.
- `ambient_palette` events form a persistent background until the next
  ambient event starts. Other events (`magic_flash`, `travel`, `surprise`,
  `dim`, `lightning`, `beat`, `footsteps`, `music`) are overlays that are
  active only within their window. Any overlay can carry `chance` (0..1) to
  fire on only some passes.
- `music` events read live `AudioFeatures` passed to `render`; everything
  else stays a pure function of time.
- Effects flagged `prefersStreaming` change faster than the REST API can
  follow; the UI recommends an entertainment area for them.
- Randomness is reseeded on every pass of the timeline, so stories vary
  between loops while staying reproducible for a given seed.
- `EffectPlayer` advances effect time by wall time × speed and feeds a
  `LightOutput`. `RateLimitedLightOutput` keeps REST traffic within ~10
  commands per second, giving the budget to the lights whose state changed
  most, with transitions matching the time since their last update. A lamp
  whose command failed is tried again after 250 ms, then twice as long each
  time up to 5 s. When nothing has gone through for 4 s it calls `onTrouble`
  (again every 30 s, and once when the lamps answer): `PlaybackController`
  refreshes the bridge, which finds it at a new address or says it is gone.
- `FlashGuard` keeps every lamp, and the room as a whole, under three
  flashes a second: after a clear rise in light, colour-weighted light or
  redness the next one waits 400 ms, whatever the speed slider says. It is
  off only for effects with `hasRapidFlashes` (lightning, beats, music),
  which warn before they play, and on for those too with "Soften flashes".
  `flash_safety_test.dart` plays every other built-in effect at three times
  its speed and counts.
- Hue Entertainment streaming is just another `LightOutput`, so effects do
  not change when the transport does.

### Entertainment streaming (`lib/src/core/hue/entertainment`)

Fast effects (lightning, flashes, music) need more than the REST budget of
~10 commands per second. With an entertainment area (created in the Hue
app) LumiFX streams every channel at 50 messages per second:

1. `GET /auth/v1` returns the `hue-application-id`, used as PSK identity
   (falling back to the application key).
2. `PUT entertainment_configuration/{id}` with `action: start` reserves the
   area; only one app can stream to it at a time.
3. A DTLS 1.2 handshake on UDP 2100 with the `clientkey` from pairing as
   PSK and `TLS_PSK_WITH_AES_128_GCM_SHA256`.
4. HueStream v2 messages (xy + brightness, ≤ 20 channels each) are sent on
   every player tick (20 ms), and repeated twice a second while paused,
   because the bridge closes an idle stream after ~10 s.
5. Closing sends `close_notify` and `action: stop`.

The stream is one-way, so a bridge that drops it silently (another app took
the area, a reboot) would go unnoticed. `EntertainmentSession` therefore
polls the area's REST `status` every 5 s and ends the session (reported in
the player as "Streaming stopped by the bridge") when it is no longer
`active`; a lost UDP socket or a DTLS alert ends it at once.

Channels are ordered left to right (then front to back) from their
positions, so effects that move across slots move across the room.

**DTLS** is a small client written in Dart (`dtls/`), because Flutter has no
DTLS and OpenSSL is not available on iOS/Android. It deliberately supports
only what Hue needs: one PSK cipher suite, cookie exchange, retransmission,
fragment reassembly, AES-GCM records. The server is authenticated by its
Finished message, which requires the PSK. It is tested against
`openssl s_server` (`test/core/hue/dtls_interop_test.dart`,
`entertainment_test.dart`); CI runs those tests. If it ever proves
insufficient, the alternative is a native plugin (BouncyCastle on Android,
Network.framework on iOS) behind the same `EntertainmentSession`.

### Entertainment area editor (`lib/src/features/entertainment`)

Areas can be created without the Hue app: the editor lists lights whose
`entertainment` service is a renderer (at most 10 per area), lets the user
drag them on a top-view map (x left→right, y back→front, height
low/mid/high) and saves through `POST`/`PUT entertainment_configuration`
with `locations.service_locations`. A gradient light gets two positions, its
ends (the most the bridge takes; the channels in between are its own). An
area made elsewhere keeps what the map does not show: both ends of a strip
and each lamp's `equalization_factor`.

### Music Sync (`lib/src/core/audio`, `lib/src/features/music`)

- The microphone delivers 44.1 kHz mono 16-bit PCM (`record` plugin), with
  automatic gain and noise suppression off so dynamics survive.
- `AudioAnalyzer` runs a 1024-sample Hann-windowed FFT every 512 samples
  (~11.6 ms): RMS and bass (20-250 Hz), mid (250-2000 Hz), treble
  (2-8 kHz) energies, normalised by slowly decaying peaks (automatic gain)
  behind a noise gate.
- Beats are spectral-flux onsets (30 Hz-4 kHz, log magnitudes) above an
  adaptive threshold (`max(mean + 2.5σ, 1.5·mean)` over ~0.75 s), at least
  280 ms apart; tempo is 60 / median of the last 8 intervals.
- `MusicSyncController` keeps the latest features and ages the beat timing
  to the moment the player reads them. The microphone runs only while a
  Music Sync effect is playing; audio is never stored or sent. The audio
  session never silences other apps: no audio-focus request on Android
  (interruptions do not pause the capture), a `mixWithOthers`
  play-and-record session on iOS that resumes by itself after a call, and
  no Bluetooth routing (a Bluetooth speaker would otherwise drop to the
  hands-free profile). A stream that stalls decays to silence; one that
  ends is reported.
- Analysis is verified on synthetic kick tracks, noisy backgrounds, steady
  noise and pure tones (`test/core/audio`).
- `AudioInput` is the source abstraction: `MicrophoneAudioInput` (the
  `record` plugin) and, on Android 10+, `PhoneAudioInput`, which feeds the
  same analyser with the audio the phone itself plays through Android's
  playback capture. The native side (`PhoneAudioCapture.kt`,
  `PhoneAudioCaptureService.kt`) asks for the media-projection consent,
  runs a `mediaProjection` foreground service with a notification, reads
  an `AudioRecord` built on an `AudioPlaybackCaptureConfiguration` and
  streams 16-bit mono PCM over an event channel; apps that opt out of
  capture are silent to it. The user picks the source in Settings
  (`PreferencesController.musicSource`); `PlaybackController` falls back
  to the microphone where phone audio is unavailable and switches sources
  mid-effect when the preference changes. The Dart side is tested against
  a mocked channel (`test/core/audio/phone_audio_input_test.dart`); the
  native capture needs a real device (`docs/QA_CHECKLIST.md`).
- An app that keeps its audio from being captured gives nothing but zeros.
  `MusicSyncController.isMute` is true after five seconds of them;
  `PlaybackController` then asks Android whether something plays at all
  (`SoundCheck`, `AudioManager.isMusicActive`) and, if so, sends the
  `phoneAudioBlocked` notice, whose button switches to the microphone.

### Follow the Song (`lib/src/core/song`, `lib/src/features/song`)

- **What plays** (`NowPlayingSource`): on Android `NowPlayingChannel.kt`
  reads the active media sessions, the same title, artist, length, cover
  and position every music app gives the lock screen; Android requires
  notification access for it, through the listener that Notification
  lights already have. On iOS `NowPlayingBridge` (Songs.swift) reads the
  system music player, that is Apple's Music app alone. Nothing is read
  while no one listens to the stream. `NowPlaying.positionAt` goes on by
  itself between two messages.
- **By ear** (`SongEar`, iOS, off by default): the microphone's PCM, which
  Music Sync captures anyway, also goes to ShazamKit (`SongEarBridge`) for
  up to 12 s at a time: until a song is known, then every 20 s, and more
  and more seldom when nothing is recognised. Two failures in a row mean
  "not here": it is tried again every two minutes.
- **The words** (`LrclibLyrics`, off by default): title, artist and length
  go to lrclib.net, exactly first, then as a search. `tidySong` drops what
  video sites and labels add ("Official Video", "Remastered", "feat."); a
  record counts only with the same title and artist and a length within
  3 s, so a live version never drives the studio one. Records timed word
  by word win. The body is parsed in an isolate straight into a `SongMap`:
  the words themselves go no further. Results are remembered until the
  app closes, a song is looked for only after 0.9 s (not while skipping),
  and a busy service is asked again after its `Retry-After`, three times.
- **`SongMap`**: moments (a `SongThing` at a time), parts and feelings.
  `readLine` looks for 80 things (fire, storm, sea, footsteps, a bell,
  ten colours…) in the word lists of `song/words/`, one file for each of
  the eight languages, chosen by `languagesOf` (small words tell the
  language) and by what the record says. A list holds whole words, word
  beginnings (`danc*`) and ways of saying, the longest first; words that
  mean something else as often are left out or listed under `other`.
  Without a time for each word, it is where its letters fall in the line,
  at the pace of that song.
- **What is denied does not light up**: `not` words hold for the words that
  follow, until a comma or a word that turns the sentence (`turn`: "but");
  `notAfter` ones look back (German "nicht", French "pas"), `undo` ones
  take the denial away ("don't stop dancing"), and a question ("don't you
  wanna dance?") denies nothing. Japanese denies at the end of the verb
  and has rules of its own (`readJapanese`).
- **How often**: things weigh from 1 (heart, home) to 4 (fireworks); the
  more they say, the sooner they may come back (5 s after another moment
  for the telling ones, up to 12 s for the common ones, 30 s for the same
  common one, half a second between colours). A chorus is two lines or
  more that come back after 20 s; 8 s without words are instrumental.
- **Feelings** (`SongFeeling`: joy, sorrow, love, energy): each verse adds
  up its words of feeling and part of what its things suggest; the whole
  song and the verses beside it count a little, every chorus feels the
  same, and a feeling holds for 10 s at least, so the room never flips
  back and forth. It is an estimate from words alone: too few of them, and
  there is none.
- **`SongFollower`** ticks every 50 ms: it dresses the player in
  `songLook` (calm, plain, verse, chorus, instrumental; with or without
  the rhythm; a feeling mixes two colours of its own with the cover's and
  changes speed, brightness and how long a beat stays) and lays
  `thingLook` over it with `EffectPlayer.showOver`, ahead by the lamps'
  latency; sudden things (`isSudden`) come in at once, the others softly. A jump of the position never makes up for
  the moments skipped. The lead does not count the speaker's delay for a
  song heard in the room, which is late already.
- **A cover of one colour** (`isOneColour`: its hues within a fifth of the
  wheel, or none at all) is only how the song starts. `openPalette` adds
  the colours beside its own after 20 s, the opposite one after 45 s and
  the rest of the wheel after 75 s, each step sliding in over 4 s; a
  chorus brings them all at once, 12 s after the start at the soonest. The
  time counts from where the song was found, so one joined halfway starts
  from its cover too, and its own colours are always among the others. A
  cover of several colours stays as it is. `songLook` slows down as the
  colours grow, so that each lasts as long.
- `LightingEffect.followsSong` makes the microphone optional: refused, the
  effect goes on with colours and words.
- Tests: `test/core/song`, `test/features/song_follower_test.dart`,
  `test/widget/song_card_test.dart`. The native sides need real phones.

### TV Sync (`lib/src/core/camera`, `lib/src/features/tv`)

- `PluginCameraInput` opens the back camera through the `camera` plugin at
  the low preset (YUV 4:2:0 on Android, BGRA on iOS) and samples a frame
  at most every 90 ms; frames arriving while one is being read are
  dropped.
- `sampleScreen` reads about 64 × 48 pixels of the middle 70 % of the
  picture, splits them into eight zones left to right as the user sees the
  TV (the sensor orientation and the device orientation give the
  clockwise quarter turns), averages each zone, raises its saturation a
  little and returns a colour at full value plus a brightness. Frames
  whose buffers are too short are skipped. Tested on synthetic YUV and
  BGRA frames in every rotation (`test/core/camera`).
- `TvSyncController` smooths the zones between frames and drops them when
  no frame arrived for 1.5 s, so the lights fall back to the effect's dim
  background instead of freezing. `PlaybackController` starts it like the
  microphone (on play and resume, stopped on pause, switch and stop) and
  stops TV Sync when the app goes to the background, where the camera
  closes. The renderer's `screen` event gives each light the average of
  its share of the zones. Nothing is recorded, stored or sent.

### Generated effects: timers, parties, games, weather

Some effects are made on the spot rather than taken from the catalogue.
Their ids start with `gen:` (`LightingEffect.isGenerated`), so they are
never kept as recently played, favourited or scheduled, and the ones that
play once (`isLooping: false`) are stopped by `PlaybackController` at
their end with a `finished` notice.

- `LightTimer` (`lib/src/features/timers`) builds a `countdown` event that
  turns the lamps from one colour to another one after the other.
- `Birthday` (`lib/src/features/fun/birthday.dart`) builds the candles
  (one spark per year, then a warm flicker for up to ten minutes) and the
  party (darkness, a flash, confetti, a rainbow). Name and age travel in
  the id, so `narrationOf` can greet the person. `BlowDetector` hears a
  blow on the microphone: RMS above 0.3 of full scale for 350 ms.
- `GamePlan` (`lib/src/features/fun/light_games.dart`) draws a game's
  phases from a seed (whole seconds, so the calls line up with the
  read-along lines) and turns each phase into ambient, flash, travel,
  surprise and countdown events. `GameScreen` shows the current phase by
  the player's position.
- `weatherEffect` (`lib/src/features/weather`) maps an Open-Meteo reading
  (WMO code, day or night, temperature) to a looping scene.
  `OpenMeteoWeather` (`lib/src/core/weather`) sends only the typed city
  and the chosen coordinates. The other clients of services outside the
  home are Hue discovery, Hue's remote control and LRCLIB; a new one must
  be added to the opening of `docs/PRIVACY_POLICY.md`, in both languages.

More generated effects follow the same pattern: `PathStory` parts
(`lib/src/features/paths`: a part with a turn waits ten minutes on its
last background for the choice), `SimonGame.background` (the colours are
live flashes, see below), `BreathingPattern.effect` (the `ramp` event
glides brightness and colour, eased), `Pomodoro` (countdown and break
phases), `Advent.effect` and `Countdown.effect`. Each is parsed back
from its id by `narrationOf` so its words are read along and aloud.
`KidRoutine` (`lib/src/features/routines`) shows its steps with the
`progress` event (a still bar across the lights, `value` of them lit, one
after the other); its stars are day keys (`yyyy-mm-dd:routine`) in the
preferences, one set per child (see Child profiles below).
`MonsterHunt` (`lib/src/features/bedtime/monster_spray.dart`)
answers each spray with a live flash (below) and ends in a guardian
scene under the sleep timer, which fades it out and switches the lights
off. `Cinema` (`lib/src/features/cinema`) phases are non-looping ramps
and holds (the film holds four hours, the intermission twenty minutes),
so their end puts the lights back as they were. `routeForPlaying`
(`playing_route.dart`) parses each kind back from its id, so the
mini-player opens the feature's own screen.

`EffectPlayer.flashNow` (and `PlaybackController.flash`) overlays one
colour on every light at once, for a set time, over whatever the effect
renders: the memory game answers taps with it. With `at` (0 the first
slot, 1 the last, like the renderer's `position` target) it lights only
the slot nearest that place along the room: the light piano's keys and
the Halloween party's red eyes.

### Around the house (`lib/src/core/hue/hue_house*.dart`)

Routines the bridge runs by itself, created and read back by the
`HueHouseRoutines` extension (a part of `hue_bridge_client.dart`):

- Away mode: two older-API schedules per room (on, off) with the
  bridge's randomised times (`W127/T19:00:00A00:30:00`), rooms 15 minutes
  apart; tagged `lumifx:<token>:away-on|away-off` in the description.
  The off days move one day on for a window past midnight and one more
  when the stagger pushes the time past midnight again.
- Night path: two older-API rules on a `ZLLPresence` sensor, named
  `lumifx:<token>:path-on|path-off`: presence true + changed inside the
  night window switches the room on dim; presence false for N minutes
  (`ddx`) switches it off, with the window extended a little.
- Natural light: five scenes and a `smart_scene` (newer API) with week
  timeslots; the bridge does not say who made a smart scene, so LumiFX
  remembers the ids it created in the preferences.

Everything is removed together, and a refused part removes what was
already created.

### What is saved (`lib/src/features/library/preferences_controller.dart`)

One JSON text holds every preference. Each value is read on its own: one
of the wrong kind falls back to its default, the others stay. A text that
is no JSON at all is copied to `lumifx.preferences.v1.broken` before
anything is written over it; a store that cannot be read is tried three
times, and if it still fails nothing is written until the next start.

`exportAll`/`restoreAll` give and take the same JSON for a backup, less what
is this phone's own (`_ofThisPhone`: its mark on the bridge, the circle
around home, the calendar, kids mode's lock). A new value saved in
`_snapshot` and read in `_apply` is in the backup too.

### Kids mode (`lib/src/features/kids`)

`KidsModeScreen` is a route named `/kids` under a `PopScope` that cannot
pop; `PlaybackShell` hides the mini-player while it is locked, whatever page
is on top (it leads to the whole app), and `LinkHandler`
neither opens screens nor imports while `preferences.kidsLocked`, nor
does a home-screen shortcut open the player; a link that means nothing is
swallowed, or the navigator would open a second home over it. The
app reopens it at start while locked. Leaving takes a sum (11–19 plus
6–14) in `GrownUpGate`, another one after a wrong answer and a wait of 3 s;
`GrownUpGate.ask(context, title:)` puts the same
sum in front of grown-up actions elsewhere (the star shop), asked there
in neutral words ("To go on, type the result of a + b.") rather than
the kids mode ones.

### Voices (`lib/src/core/speech/voice_recordings.dart`)

`FileVoiceRecordings` keeps one AAC file per line of a user story under
the app support directory (`voices/<story>/<second>.m4a`), indexed at
start; `ReadAloud` plays a recorded line in place of the system voice,
and plays recordings even with Read aloud off. When a story is edited,
`rearrange` moves each recording to its line's new second and deletes those
of lines taken out. Moments at the same second are one line.

The app's own stories are recorded the same way, under the effect's id
(`VoiceRecordingScreen.linesOf`, `FamilyVoicesScreen`). What is recorded
there is `spokenLinesOf`, not the lines on screen: a sentence with lights
of its own is a recording of its own, so the lights wait for each. The key
is the second a line comes at: an update that moves a line of a story must
`rearrange` its recordings, or they are no longer heard.

### Speech and photos

- `ReadAloud` (`lib/src/features/effects/read_aloud.dart`) follows the
  app-wide `PlaybackController`: while an effect with words plays and the
  preference is on, it speaks each new line of `narrationOf` through a
  `Speaker` (`TtsSpeaker` wraps `flutter_tts`) in the `story` style, and
  stops on pause or stop.
- Voices (`lib/src/core/speech/speaker.dart`): `SpeechVoice.fromPlatform`
  reads the plugin's voice maps into a `VoiceQuality` (iPhone
  premium/enhanced/default, Android very high/high/normal; Eloquence and
  the old novelty voices count as `novelty`) and leaves out voices that
  are not downloaded and the user's Personal Voice. `voicesFor` keeps a
  language's voices (another country's only when there is none), best
  first, offline before online at the same quality, novelty only when
  nothing else exists; `bestVoice` is the first that works offline.
  `TtsSpeaker` reads with the voice chosen in Settings
  (`PreferencesController.speechVoices`, by speech language) while the
  phone has it, else `bestVoice`; the voice is set after the language,
  which clears it on iOS. A story is slower (rate 0.42, pitch 1.05) and
  queued a sentence at a time (`sentencesOf`), so the voice pauses
  between sentences; game calls stay at 0.45. Settings › Storyteller voice
  (`VoiceScreen`) lists the voices for the app's language, plays a line
  with the one tapped, and says where to download a better voice when
  only basic ones are installed; tested in
  `test/core/speech/speaker_test.dart` and the app tests.
- `PhotoPicker` deletes what the system picker copied into the app's
  temporary folder: the small copy it hands over and, on Android, the
  whole photo in a folder of its own (`discardPickedOriginal`).
- `paletteFromImage` (`lib/src/core/color/photo_palette.dart`) decodes a
  photo at 64 px wide and groups its pixels into 24 hue bins plus whites;
  vivid pixels weigh more, dark and grey ones are ignored, close hues are
  merged and washed-out ones strengthened for the lights.

### Music box and light shows (`lib/src/core/sound/melody*.dart`, `lib/src/features/music_box`)

- A `Melody` is a list of `Note`s (a MIDI pitch, 0 for a rest, held for
  some beats) at a tempo, with an `Instrument`: a music box for the three
  lullabies, little bells for the three carols. The tunes
  (`melodies.dart`) are traditional, long in the public domain, written
  out note by note.
- `synthesizeMelody` renders the tune `times` times through: each note is
  a few sine partials (harmonic for the music box; inharmonic, ringing
  longer for the bells) with a 4 ms attack and an exponential decay,
  ringing a little past its length; the whole is then normalised.
  Nothing is recorded. `AudioplayersSoundPlayer` writes it once as a WAV
  in the temporary folder (`v1_melody_<id>_x<times>`), like the ambient
  sounds, and plays it once instead of in a loop.
- `melodyEffect` (`melody_lights.dart`) turns the same `timeline` into
  lights: a dim (lullaby) or festive red, green and gold (carol)
  `ambient_palette` and one `magic_flash` per note on the light at its
  pitch, through the renderer's `position` target (0 the first slot, 1
  the last), so low notes sit on one side of the room and high ones on
  the other. The id (`gen:melody:<id>:<times>`) is all `soundscapeOf`
  needs to find the tune, so sound and lights start, pause and stop
  together like any effect's sounds. It does not loop; "Then fade out the
  lights" calls `PlaybackController.switchOffAtEnd`, which fades the
  lights out and switches them off when the tune ends (as the sleep
  timer does). A tune always plays at its own pace: `effectiveSpeed`
  is 1 for an effect with a melody whatever the speed slider says, so
  the lights never run ahead of the music.
- The thunder and the piano's notes are cues on top of the soundscape:
  `SoundPlayer.stopCues` silences them (and any still being rendered)
  at stop, pause and when sounds are switched off, apart from `stop`,
  which a new soundscape calls too.
- Tested in `test/core/sound/melody_test.dart`.

### Light shows (`lib/src/core/sound/score*.dart`, `show_music.dart`, `lib/src/features/shows`)

- A `Score` is a piece for several voices. Its `Passage`s have a tempo and
  a loudness (which may change evenly to `bpmTo` and `loudTo`), the `tune`
  the lights follow, the lines that accompany it and drum patterns. Lines
  are text: `c4 d4:.5 e4+g4:2 | r |` is a note, a shorter one, a chord, a
  bar line and a rest; a length holds until the next one, a line shorter
  than its passage goes round again, and a bar line in the wrong place
  throws (`show_music_test.dart` reads every line of every piece). Both
  `Melody` and `Score` are `Tune`s, all that the sound player needs.
- `synthesizeScore` plays it with additive and filtered-noise voices, in a
  hall whose size the piece chooses. The tune has a buffer of its own: in
  each passage it is brought at least level with the rest as a phone's
  loudspeaker plays them (without the low bass), then the loudness is
  evened out so that a quiet beginning is still heard, and a soft limit
  keeps it from breaking up. A minute and a half of music takes well under
  a second on a computer; the player makes it in an isolate, keeps it as
  a WAV in the temporary folder (`SoundFiles`, until the app is updated)
  and
  `PlaybackController.prepareShow` asks for it ahead (when the player
  opens, and for the next show of a concert).
- The pieces (`show_music.dart`) are by composers long in the public
  domain, arranged here, plus one track of our own; nothing is recorded or
  taken from an existing arrangement.
- `LightShow` (`light_show.dart`) works its events out from the score the
  first time they are asked for. A `Look` per passage has the background,
  the colours of the notes and the moves, which take turns every four
  bars: `tune` (the lamp at the pitch of each note), `pulse`, `halves`,
  `steps`, `follow` (a spot along a fast run) and `wave`. When notes come
  faster than lights may change, the strongest are kept: first beat of
  the bar, then the middle one, the other beats, the notes of the tune.
  Whole-room moments are at least 0.42 s apart and notes that pass from
  lamp to lamp 0.21 s, so the `FlashGuard`, which keeps every show within
  three flashes a second, has little to hold back (at most a frame in
  twenty, `light_show_test.dart`). Cymbals light
  the whole room, and so does the last note, which rings out.
- Two event types serve them: `notes` (moments in milliseconds, and where
  each one shines) and `follow` (a path of points); `ambient_palette`
  takes a `swell`, how much brighter it is at its end.
- `EffectKind.show` is a kind of its own: it does not loop, has no speed
  slider, is synchronised to the music like the melodies (`followsTune`)
  and stops without a notice. In a playlist it plays to its end whatever
  the playlist's minutes say; `Playlist.once` (the concert, never saved)
  stops after the last one. With a sleep timer set, a show or a concert
  begins again until it is time to switch the lights off. `concertShows` picks the programme: Christmas
  pieces only in season, Happy Birthday never.
- To add one: write the score, run `show_music_test.dart`, add its
  `LightShow` with a `Look` per passage, its name and description in the
  eight ARB files and in `app_text.dart`, and run
  `tool/gen_ios_intents.py`.

### Story maker (`lib/src/features/tales`)

- A `Tale` is a `TaleHero` (eight, each with a default name, a colour and
  a description), a `TalePlace` (seven, each with a palette), a
  `TaleQuest` (seven problems, each with its solution) and the name typed
  (at most 24 characters: it is read five times). "Surprise me" draws the
  three at random and keeps a typed name.
- The words are ARB strings with the name as a placeholder: intro,
  place, problem, solution and ending, at fixed seconds (0, 9, 19, 30
  and 42 of 56). The hero always comes as a name with a description after
  it ("Sam, a baby dragon who…"), and the ARB descriptions tell
  translators the lines must not depend on the hero's gender, so any
  name reads right in every language. Every sentence is written in the ARB
  files: there is no AI and no network.
- `Tale.effect` gives each line its lights: the hero's colour travelling
  in, the place's palette with an accent (fireflies, a sweep of stars, a
  rainbow of flashes), the adventure's own events (the star carried back
  to the sky, the rainbow's colours coming back lamp by lamp, footsteps
  to a golden chest…) and a warm `ramp` from 45 % down to 6 %. It does
  not loop.
- The id holds everything (`gen:tale:<hero>:<place>:<quest>:<name>`,
  the name URI-encoded), so `Tale.of` rebuilds the tale for
  `narrationOf` (read along, read aloud) and for the mini-player. Tested
  in `test/features/tale_test.dart`.

### Learning games (`lib/src/features/learn`)

- `CountingGame` draws a number of blinks from 1 to the current highest
  (3 at first, one more after three right answers in a row, up to 9;
  never the same number twice in a row) and a colour for each. The screen
  plays a dim background and blinks with `PlaybackController.flash` (600
  ms on, 450 ms dark) together with a lamp on screen; a right answer
  flashes gold and, with sounds on, the `Speaker` says the number in the
  app's language.
- `LearnColour` has eight colours, each a one-colour scene
  (`gen:colourword:<colour>`) and a word in each of the app's eight
  languages (`colourWords`, in code rather than in the ARB files, because
  the language learnt is not the app's). The `Speaker` says the word with
  that language's voice (`speechLanguage`), whatever the app's language.
  `ColourQuiz` picks a colour (never twice in a row) and three others, in
  any order. Speech follows the Sounds setting and uses the phone's own
  text-to-speech, as Read aloud does.
- The preferences keep Count the lights' best score (`countingBest`, the
  most right answers in one game) and the language chosen last in
  Colours in another language (`learnLanguage`).
- Tested in `test/features/learn_test.dart`.

### NFC stickers (`lib/src/core/nfc`, `android/.../NfcChannel.kt`)

- `NfcWriter` is the Dart side of the `com.lumifx/nfc` method channel
  (`isAvailable`, `isEnabled`, `write`, `cancel`, `openSettings`); on
  iOS `ChannelNfcWriter` answers "unavailable" without calling it.
- On Android, `write` puts the activity in NFC reader mode (NFC-A, B, F
  and V) and waits. On a tag it writes one NDEF message with a single URI
  record (`NdefRecord.createUri`): an NDEF tag is checked for being
  writable and big enough first, a blank `NdefFormatable` tag is
  formatted with the message, anything else is "not NDEF". The answer is
  the name of an `NfcWriteResult` (`written`, `readOnly`, `tooSmall`,
  `notNdef`, `unavailable`, `failed`, `cancelled`); a new write or
  `cancel` answers the waiting one with `cancelled` and leaves reader
  mode.
- Reading needs no code: the manifest's `NDEF_DISCOVERED` filter for the
  `lumifx` scheme opens `MainActivity` with the link when the unlocked
  phone touches the sticker, and `LinkHandler` takes it like any other
  link. Permission `android.permission.NFC`; `android.hardware.nfc` is
  not required, so phones without NFC still install the app. No plugin
  was added.
- On iPhone LumiFX does not use Core NFC (no entitlement): the screen
  explains the Shortcuts app's NFC personal automation, with a link
  copied from `readyLinks`, which now also offers Start bedtime
  (`lumifx://app/bedtime`).
- `test/core/nfc/nfc_writer_test.dart` covers the channel; the radio
  needs a device.

### Notification lights, Android (`lib/src/features/notifications`, `NotificationLights.kt`, `NotificationLightsService.kt`)

- The user's choices (`NotificationLightsSettings`: on or off, the room
  or zone, a rule `package → #RRGGBB` per app, quiet hours from 22:00 to
  07:00 by default) live in the preferences. The apps to choose from are
  the launcher activities (a `<queries>` entry for MAIN/LAUNCHER, no
  `QUERY_ALL_PACKAGES`).
- `NotificationLightsSync`, created by the app, listens to the
  preferences and the bridge and pushes `notificationConfig(...)` as JSON
  to the native store (`com.lumifx/notification_lights`, `configure`):
  the bridge's host and id, the certificate fingerprint pinned at
  pairing, the application key, the lights of the chosen room with
  whether each takes colour, each package's colour as CIE xy, and the
  quiet hours. It sends only when the JSON changes; it sends null (which
  clears the store) when the feature is off, has no apps or no bridge is
  paired, and keeps the last copy while a paired bridge is out of reach.
- `NotificationLightsStore` keeps the JSON in the app's private shared
  preferences, encrypted with AES-GCM under a key generated in the
  Android Keystore, since it holds the bridge key. A key lost with a
  restore reads as nothing until the app sends the config again.
- `NotificationLightsService` is a `NotificationListenerService`, bound
  by Android only once the user allows notification access. On each
  posted notification it reads the `packageName` and nothing else (never
  the title, text or extras), skips LumiFX itself, ongoing notifications,
  group summaries, apps without a rule and the quiet hours, and flashes
  at most once per 15 s per app. It stores nothing.
- `BridgeSignal.flash` PUTs to `/clip/v2/resource/light/<id>` for each
  light: `signaling` with `on_off_color` in the app's xy (`on_off` for
  white lights) for 3 s, or `alert: breathe` where the light refuses
  signalling. It talks to the bridge over HTTPS with its own trust
  manager, which accepts only a certificate whose CN is the bridge id and
  whose SHA-256 matches the pinned fingerprint (the rule of
  `BridgeCertificatePin` in Dart), and checks the host name. So the
  service flashes with LumiFX closed, without the Flutter engine. "Try
  it" runs the same flash with the stored config.
- iOS has no equivalent: no app may see other apps' notifications.
- The colour dots on the screen are named for screen readers in the
  app's language: `NotificationLightsSettings.colorNames` maps each
  colour offered to a `LearnColour`.
- `test/features/notification_lights_test.dart` covers the settings, the
  config and the sync; the service needs a device.

### Lock screen and background audio on iPhone (`lib/src/core/live_activity.dart`, `ios/Runner/AppDelegate.swift`, `ios/LumiFXWidget/PlayingLiveActivity.swift`)

- While an effect plays or is paused on a room or zone (not the preview)
  and "Keep playing with the screen off" is on, `_syncLiveActivity` in
  `app.dart` sends a `LiveActivityState` (effect name, room, playing or
  paused, up to four of the effect's colours as ARGB, the translated
  "Stop") over `com.lumifx/live_activity`, only when it changes, and
  ends it when playback stops.
- `LiveActivityBridge` in `AppDelegate.swift` (iOS 16.1+, ActivityKit)
  requests an `Activity<PlayingAttributes>` or updates the one shown
  (`ActivityContent` from 16.2), and answers false when Live Activities
  are switched off; `end` ends them at once. `NSSupportsLiveActivities`
  is set in `Info.plist`.
- The widget extension draws it: `PlayingLiveActivity` is an
  `ActivityConfiguration` for the lock screen and the Dynamic Island
  (expanded, compact and minimal). `PlayingAttributes` is declared in
  both targets and the two must stay alike. Stop is a link to
  `lumifx://app/stop`: it opens the app, which stops the effect and puts
  the lights back. The extension's `@main` is now the `LumiFXWidgets`
  bundle (the favourites widget plus, from 16.1, the Live Activity); see
  `docs/IOS_WIDGET.md`.
- iOS suspends an app soon after it leaves the screen unless it plays
  sound. `UIBackgroundModes` declares `audio`, and the sound player's
  session is now `playback` with `mixWithOthers` (it was `ambient`), so
  LumiFX's sounds are heard with the silent switch on and mix with other
  apps' audio. `_syncBackground` lets playback go on in the background on
  iOS only when the effect has ambient sounds or a tune, Sounds are on
  and the screen-off setting is on: the sound keeps the app, and with it
  the effect's output to the bridge, running while locked. Silent
  effects still stop when the app leaves the screen, and the Live
  Activity goes with them, except in the middle of a bedtime or of a
  playlist going on by itself: there they get `Soundscape.hush`, a sea at
  30 % of the volume, or the lights would stay on all night.
- On Android the foreground service lasts while an effect plays or is
  paused (the sleep timer goes on). Where Android refuses to start it
  (`_backgroundRefused`), the effect stops cleanly as the app leaves the
  screen, and the service is asked for again when it comes back.
- `test/core/live_activity_test.dart` covers the channel and the app
  tests when it is shown; the lock screen needs a device.

### Links to screens (`lib/src/features/links/screen_links.dart`)

- `lumifx://app/go/<slug>` parses to a `ScreenLink` of an `AppScreen`
  (ritual, routines, star-shop, story-maker, lullabies, monster-spray,
  piano, games, cinema, timers, breathing, simon, counting, colour-words,
  colour-mixing, morse, hot-and-cold, halloween, nap, noise). `LinkHandler` pushes `screenOf(screen)` under
  the route name `/go/<slug>`, unless that route is on top already or
  kids mode is locked. The ready-made links (and so NFC stickers) offer
  the ritual and the routines.

### Secret messages in Morse (`lib/src/features/learn/morse*.dart`)

- `MorseMessage` folds the typed text with `foldForSearch` (lower case,
  accents removed), keeps the letters A–Z and digits of `morseCode` and
  skips anything else; at most 30 characters are typed.
- Timing is counted in units of 350 ms: a dot is one unit of light, a
  dash three, with one dark unit between the signals of a letter, three
  between letters and seven between words. The fastest it gets (dots)
  is under 1.5 flashes a second, so the effect needs no flashing
  warning.
- `effect` is a generated, non-looping effect
  (`gen:morse:<RRGGBB>:<text>`, the text URI-encoded) with a dim navy
  `ambient_palette`, a one-second lead, then one `magic_flash` on every
  light per signal in the chosen colour. `letterAt(position)` gives the
  letter being sent at the player's position, which the screen lights
  up with its code; `MorseMessage.of` parses the id back for the
  mini-player. Tested in `test/features/morse_test.dart`.

### Hot and cold (`lib/src/features/fun/hot_cold*.dart`)

- Eleven levels, 0 (freezing) to 10 (boiling), starting at 2. Each level
  is a looping one-colour scene (`gen:hotcold:<level>`) whose colour is
  interpolated along six stops from icy blue to fiery red, with
  brightness and speed rising with the heat; Warmer and Colder switch
  between them with `switchEffect`, so the lights cross-fade.
- `wordOf` puts the levels into five words (freezing, cold, warm, hot,
  boiling); the `Speaker` says the word in the app's language only when
  it changes and Sounds are on. Found it! plays
  `gen:hotcold:found` once: a bright four-colour palette with white
  confetti (`surprise`) for 8 s. Tested in
  `test/features/hot_cold_test.dart`.

- Guess mode: `MorseQuiz` draws a letter (never the same twice in a
  row) and three others; the lamps flash the letter as a one-letter
  `MorseMessage`, as often as asked, until the right one is tapped.

### Light piano (`lib/src/features/music_box/light_piano*.dart`)

- Recording keeps `(Duration, key)` pairs from a `Stopwatch` (at most
  400); play-back replays them with the same gaps through the same
  press path (sound and one-lamp flash), stopped by a generation
  counter when the screen closes or the mode changes.

- `pianoKeys` are the eight white keys from middle C (MIDI 60) to the
  next C (72), each with a rainbow colour. A press calls
  `PlaybackController.note` and `PlaybackController.flash` with `at`
  set to the key's place (`index / 7`) for 900 ms, over the dim
  `gen:piano` background, which starts with the first press.
- `SoundPlayer.note` is single-note playback: `AudioplayersSoundPlayer`
  synthesises one music-box note with `synthesizeMelody`, writes it once
  as a WAV (`v1_note_<instrument>_<midi>`) and plays it on up to four
  low-latency players (`PlayerMode.lowLatency`) taking turns, so quick
  notes ring on together. It stays silent when Sounds are off.
- Learn a song: `pianoKeyFor` folds a note to the key of the same pitch
  class (the high C only for notes from 72 up), and `pianoSongs` keeps
  Twinkle Twinkle and Frère Jacques first, then the lullabies and carols
  whose notes all have a key. `PianoLesson` lights the next key and
  moves on only on the right one. `pianoNoteName` names the keys do re
  mi (Italian, Spanish, Portuguese, French with Ré), ドレミ (Japanese)
  or by letter (H for B in German). Tested in
  `test/features/light_piano_test.dart` and
  `test/core/effects/effect_player_test.dart`.

### Steps of your own and kept tales

- Routine steps are `RoutineItem`s: the built-in `RoutineStep` enum and
  `CustomStep` (id, name, picture index, colour; up to 12, stored in
  `customSteps`). A routine's kept steps are keys: the enum name, or
  `custom:<id>`; removing a custom step drops its key from every routine.
- `Tale.toUserStory` turns a made-up story into a `UserStory` (the
  place's palette, calm motion, 60 s, one moment per line with its
  words), saved with `saveUserStory` like any story of the user's own.

### Child profiles and the star shop (`lib/src/features/routines/child*.dart`, `star_shop*.dart`)

- A `Child` is an id and a name (at most 30 characters); the preferences
  keep up to six (`children`) and the active one (`activeChild`). There
  are none until a grown-up adds one.
- Per-child data is keyed `childId|key`: the routine steps
  (`routineSteps`) and the stars (`yyyy-mm-dd:routine`). The first child
  has an empty id and keeps bare keys, so the stars and steps saved
  before profiles existed become theirs without a migration; the others
  get a random `c…` id (it never contains `|`). `Child.uid` is the same
  child on every phone of the family (every phone has an empty `id`): it
  equals `id` except for the first child, who gets a random one. Removing
  a child drops their keys, their spent stars and the voices of their
  dreams. Up to 800 stars per possible
  child (4,800) are kept in all, the oldest dropped first.
- `starsSpent` counts what each child spent; the balance is the stars
  earned minus those. The rewards (at most 20; a name, one of eight
  pictures, a cost of 1–99) are the same for every child. Adding,
  buying and removing a reward each go through `GrownUpGate.ask`; a
  purchase spends the active child's stars and plays `gen:starshop`
  once, a gold palette with confetti for 6 s.
- The story maker offers the children's names as chips for the hero.
  Tested in `test/features/children_test.dart`.

### Bedtime ritual (`lib/src/features/bedtime/ritual*.dart`)

- `RitualSettings` (in the preferences as `ritual`) holds the steps kept,
  always in the ritual's order and at least one, the lullaby and the
  guardian light's minutes (15, 30 or 60, as for the monster spray).
- `BedtimeRitualScreen` runs the steps in turn and clears the sleep
  timer at each one (a guardian timer left by the monster spray would
  otherwise cut the story short). The routine and the monster spray are
  pushed as their own screens and the ritual moves on when their route
  pops. The story (`Tale.random` with the active child's name) and the
  lullaby (`melodyEffect`, once) do not loop: the screen listens to
  `PlaybackController.notices` and moves on at the `finished` notice for
  the effect it started. The guardian light is
  `MonsterHunt.guardian` under a sleep timer, which fades it out and
  switches the lights off. Next step skips to the following one. Tested
  in `test/features/ritual_test.dart`.

### Halloween party and motion events (`lib/src/features/fun/haunted_party*.dart`, `lib/src/core/hue/hue_buttons.dart`)

- `HueBridgeClient` reads the `data:` lines of the bridge's event stream
  (`/eventstream/clip/v2`) over one connection, for all who listen to
  `buttonEvents()`, `contactEvents()` and `passageEvents()` (motion, or a
  door opening); it closes at once as the last one stops, which an
  `async*` would do only at the next event. A bridge that loses its power
  does not close the connection: one silent for two minutes is opened again. `motionEventsOf` picks the `motion` resources, reads
  `motion_report.motion` (newer firmware) or `motion.motion`, and names
  the sensor by the last part of its `id_v1` (`/sensors/<id>`): the
  older-API id that `fetchMotionSensors` lists (`HueMotionSensor`, as
  for the night path). `fetchPassageSensors` adds the contact sensors.
- `HauntedPartyScreen` listens only while the party is started and the
  screen is open; when the stream fails or ends it listens again after
  5 s. Motion from the chosen sensor scares unless the last scare was
  less than 15 s ago (`HauntedParty.rest`); Scare now ignores the rest.
- A scare is a white flash (400 ms), a green one (1.6 s) and red eyes
  (1.2 s) on one random lamp through `flash(at:)`, with
  `PlaybackController.thunder()` on the phone (silent when Sounds are
  off). The room (`gen:haunted`) is a slow purple, green, midnight blue
  and ember palette at 8–22 % with a faint 900 ms green glint on a random
  light now and then: nothing flashes fast. Nothing is stored. Tested in
  `test/features/haunted_party_test.dart`.

### Quick Settings tiles, Android (`android/.../QuickTiles.kt`)

- `LinkTileService` is a `TileService` that opens a `lumifx://` link in
  `MainActivity` with `startActivityAndCollapse` (a `PendingIntent` on
  Android 14+, an `Intent` before); on a locked phone it waits for
  `unlockAndRun`. `StopTileService` opens `lumifx://app/stop` and
  `BedtimeTileService` `lumifx://app/bedtime`, which `LinkHandler` takes
  like any link (kids mode lets both through).
- The manifest declares both services exported, protected by
  `android.permission.BIND_QUICK_SETTINGS_TILE`, with the `QS_TILE`
  action, an icon (`ic_tile_stop`, `ic_tile_bedtime`) and a label
  (`tile_stop`, `tile_bedtime`) translated in `res/values-*/strings.xml`.
  The user adds them from the quick settings edit panel; the app asks for
  no permission and has no Dart side for them.

## Content policy

Effects and visual assets should be original. Inspiration can come from broad themes and genres, but proprietary names, artwork, audio and authored sequences from third-party apps should not be copied.

### What LumiFX never does

LumiFX is for comfort and fun. Whoever is hurt by a product can claim from
its maker, software included, and an agreement that excludes it is void
(Italy: art. 124 of the Codice del consumo as rewritten by D.Lgs. 211/2026,
from EU Directive 2024/2853, for products put on the market from 9 December
2026). A product made to prevent harm is also judged on whether it does
(art. 117). So a notice is not enough: some things are not made at all.

- No function whose failure can hurt somebody: no smoke, gas, burglar, fall
  or drowning alarms, no calls for help, no reminders for medicines, no
  baby monitor. The light alerts for sounds had smoke and CO alarms once:
  they were taken out for this.
- No text, name, icon, keyword or screenshot that promises safety, security
  or health: "a light tells you", never "protects", "guards" or "monitors".
- Functions of the house that could be mistaken for one say what they are
  not, always in sight (`LimitsNote`, `lib/src/features/common/limits.dart`):
  light alerts for sounds (accepted once before the first use,
  `soundAlertsUnderstood`), doors and windows, away mode, night path, light
  reminders, notification lights. Settings › Safety and limits says it for
  the whole app.
- Softened flashes are "gentler", never "safe".
- Translators: the ARB descriptions marked "Legal meaning" are translated in
  full.

A lawyer has not read these texts: have them read before the app is sold or
published by a company.

### Localisation (`lib/l10n`)

Strings are ARB files (`app_en.arb` is the template; Italian, German,
French, Spanish, Dutch, Brazilian Portuguese and Japanese translations sit
next to it) compiled by
`flutter gen-l10n` on every `flutter pub get` into `lib/l10n/generated/`
(git-ignored, excluded from analysis and formatting).
`test/l10n_completeness_test.dart` fails when a file misses a key or a
placeholder. Widgets read them through `context.l10n`
(`features/common/app_text.dart`).

Controllers never produce user-facing text, because they have no locale:

- `BridgeController.problem` is a `BridgeProblem` enum; `PlaybackController`
  emits typed `PlaybackNotice`s; `DtlsException` carries a `DtlsFailure`
  and the Hue layer throws typed exceptions (`BridgeBusyException`,
  `EntertainmentStoppedException`, ...). `app_text.dart` maps all of them
  to sentences, falling back to the bridge's own English message for errors
  the app does not know.
- Effect names, descriptions and collections stay in English in the
  catalog (they double as stable identifiers for tests) and are translated
  by the `EffectText` extension, keyed by effect id.
- Lamp labels in the preview are `SlotLabel`s (`PreviewLamp`,
  `UnnamedChannel`, `NamedSlot`) rendered by the UI.

Android 13+ per-app language settings read `res/xml/locales_config.xml`;
iOS lists the languages in `CFBundleLocalizations`.

### Kids mode games (`lib/src/features/kids/kids_mode.dart`)

- `KidsActivity` (piano, counting, colours, mixing) names the games kids
  mode may offer; `PreferencesController.kidsActivities` keeps the ones
  a grown-up ticked (null: all of them). They open under the route name
  `/kids/<activity>`, and `isKidsModeRoute` keeps the mini-player (and so
  the way to the player and the rest of the app) away from them as from
  kids mode itself.

### Colour mixing (`lib/src/features/learn/colour_mixing*.dart`)

- `paintMixes` lists what two paints make as on a palette (red + yellow
  = orange, yellow + blue = green, blue + red = purple, red + white =
  pink); `mixOf` reads it in either order. `ColourMix.effect` is a
  `gen:mix:<a>:<b>` scene looping over 12 s: an ambient palette of both
  paints, then a ramp up from dark in the mix and an ambient of the mix.
  `MixQuiz` never asks the same pair twice in a row.

### Nap light (`lib/src/features/bedtime/nap_light*.dart`)

- `NapLight.effect` is a one-shot `gen:nap:<minutes>` scene: a faint
  amber ambient for the rest, then a 20 s ramp to green and a green
  ambient for 20 minutes; at its end the player stops and the lamps go
  back. The screen reads the rest from the effect playing, so it shows
  the countdown again when opened from the mini-player.

### Noise light (`lib/src/features/fun/noise_light*.dart`)

- `NoiseWatch` keeps only the RMS loudness of each microphone buffer,
  as 0..1 between -60 and -10 dBFS, smoothed quick to rise and slow to
  settle. The zone (`NoiseZone`: calm, loud, too loud, by `NoiseLimit`)
  rises after 0.6 s of louder noise and falls after 2 s of calmer (the time
  counts on the same side of the zone, or voices going up and down would
  never add up), so a clap or a breath changes nothing. Each zone is a `gen:noise:<zone>`
  ambient; the screen switches effects only when the zone changes
  (clearing any leftover sleep timer), and stops the microphone (and the
  lamps) when it closes, when LumiFX goes to the background, when the
  stream ends, or when something else takes the lamps. The mini-player
  hides while a noise effect plays.

### Timer tunes and festivals

- A light timer started with `tune: true` has the id
  `gen:timer:<timer>:tune`; `soundscapeOf` gives it Twinkle on the music
  box, enough times through to cover the countdown event.
- `festivalOf` (`lib/src/features/home/seasons.dart`) reads a table of
  Diwali, Hanukkah and Lunar New Year dates (to 2035) with a window
  around each; the home shows the festival's shelf above the season's,
  as both can fall together (Diwali in Halloween, Hanukkah at Christmas).

### Round 5 notes

- `PreferencesController` keeps `napMinutes`, `noiseLimit` (a
  `NoiseLimit` name) and `teethTune` (on unless switched off); the
  screens read them when nothing was chosen on them yet.
- `KidsActivity` also offers `simon` and `breathing`; the games row in
  kids mode scrolls sideways.
- `RitualStep.breathing` (between the monster spray and the story)
  plays `BreathingPattern.flowerCandle` for one minute, captioned with
  its calls; the finished notice moves the ritual on, as for the story
  and the lullaby. Saved rituals without it keep their own steps.
- `PianoEcho` (`light_piano.dart`) makes tunes of key indices moving by
  at most two keys, never one note three times running, from 3 to 12
  notes; the screen plays them with `_press(replay: true)` and ignores
  the keys until it has finished.

### Round 6 notes

- `RoutineScreen` gives the brush-teeth step a timer button: it plays
  `LightTimer.teeth` (tune per `teethTune`), pushes `TimerRunningScreen`,
  and ticks the step if the playback's finished notice came for that
  timer meanwhile; otherwise it shows the routine's progress again.
- The ritual's guardian step speaks `ritualGoodnightName` (the active
  child's name) when `readAloud` and sounds are on.
- `PreferencesController.pianoEchoBest` keeps the longest tune played
  back in Repeat after me.

### Round 7 notes

- `RoutineScreen._doWith` opens a helper screen for a step and ticks the
  step when an effect it counts finishes meanwhile (the playback's
  finished notice): the light timers for brushing teeth and tidying up,
  and the story maker for story time (any `Tale` effect).
- The light piano's Listen first plays the lesson's melody through
  `_press(replay: true)`, which never advances the lesson.

### Round 8 notes

- `_nowEntry` (home) picks the morning routine (6:00–10:00) or the
  bedtime ritual (18:30–22:00) from `AppScope.clock`; the widget tests
  give every app a fixed clock, so none depends on the time they run.
- `RoutineScreen._doWith` runs one helper at a time (`_helperOpen` hides
  the step buttons and makes tiles wait), opens the helper only when
  `before` says it is ready (a timer that did not start is not shown),
  and keeps a sleep timer aside meanwhile, putting it back afterwards.

### Round 9 notes

- `LightingEffect.keepsRealTime` (`gen:rt:` ids, and the timers', naps',
  breathing's and the referee's): effects tied to the
  clock on the wall run at speed 1 whatever the speed set (as tunes do),
  in `PlaybackController._playerControls`.
- Light clock (`lib/src/features/timers/light_clock*.dart`): green until
  the warning, a 15 s ramp to yellow, red for the last two minutes, a
  slow red breath for three minutes after; the id keeps the occasion,
  the time (minutes since the epoch) and the warning, so the screen and
  the mini-player read it back. The screen checks the phase every second
  and speaks on a change.
- Light reminders and night switch-off (`lib/src/core/hue/hue_reminders*.dart`,
  a part of `hue_bridge_client.dart`): older-API schedules tagged
  `lumifx:<token>:remind-on:<RRGGBB>`, `…:remind-off` and `…:nightoff`.
  A reminder puts the group on in its colour with `alert: lselect`
  (breathing about 15 s) and optionally off N minutes later (moved to the
  next day past midnight); the night switch-off is one weekly schedule
  per room with `on: false` and a transition of N minutes. Edited in
  `lib/src/features/house/reminder_editors.dart`.
- Feelings (`lib/src/features/calm/feelings*.dart`): one 15-minute effect
  per feeling; anger and worry ramp to `#8FD8FF` over 90 s. Also a kids
  mode activity (`KidsActivity.feelings`); in kids mode only breathing is
  offered as help.
- Moon (`lib/src/features/bedtime/moon*.dart`): age from a known new moon
  (2000-01-06 18:14 UTC) modulo the synodic month; lit fraction
  (1 − cos)/2; eight phases. The lamps use the renderer's `progress`
  event, which takes `fromEnd` to fill from the last light (waxing: lit
  on the right, as seen from the northern hemisphere).
- Interval training (`lib/src/features/timers/interval_training*.dart`):
  10 s to get ready, work and rest in turn, a 500 ms white pulse in each
  of the last three seconds (no rapid flashes), a party at the end; the
  screen calls each part `Speaker.startDelay` early.
- Sync: `RateLimitedLightOutput` starts with a full burst, sends a change
  of 0.3 or more first (score × 10) with no transition, and a flash
  (`EffectPlayer.flashNow`) passes no elapsed time to the budget.
  (Speech and music: see "Lights in time with sound" below.) `SoundPlayer.prepare` makes the
  piano's notes (on opening the piano) and the thunder (on a storm, on
  opening the Halloween party) ahead; thunder follows lightning by
  150–600 ms.

### Round 10 notes

- Goal (`lib/src/features/fun/goal*.dart`): the effect id keeps the colours
  (`gen:goal:RRGGBB-RRGGBB`); `GoalLink` (`lumifx://app/goal[/team]`) plays
  it from a link or NFC sticker with the team kept in
  `PreferencesController.goalTeam` (a `GoalTeam` name or `#RRGGBB,…`).
  A white flash, `surprise` pops and `travel` sweeps, no rapid flashes.
- Tooth fairy (`lib/src/features/bedtime/tooth_fairy*.dart`): two one-time
  older-API schedules (`lumifx:<token>:fairy<phone>-on|-off`, autodelete)
  glow the room at `bri` 60 with `lselect` and switch it off 15 minutes
  later; the visit is kept in `PreferencesController.toothFairy`
  (`<child>|<minutes since the epoch>`), and reading the letter earns the
  star `yyyy-mm-dd:toothfairy`.
- Occasions: five scenes in `builtin_scenes.dart` (collection
  `Occasions`); "guests in 10 minutes" is a 10-minute `ramp` then a warm
  ambient, three hours long.
- Board game referee (`lib/src/features/fun/board_game*.dart`): one effect
  per turn (`gen:board:<player>:<seconds>:<players>:<turn>`), a `countdown` from the
  player's colour to red when timed; the die is `playback.flash` once
  every 600 ms.
- Hide and seek (`lib/src/features/fun/hide_and_seek*.dart`): a `ramp` to
  almost dark over the count, a flash, a dim blue search with a `travel`
  every 7 s; the screen says each number `Speaker.startDelay` before its
  second.

### Round 11 notes

- Light farm (`lib/src/features/learn/farm*.dart`): animal names and
  sounds are strings, so the voice says the sound in each language; one
  effect per animal (`gen:farm:<animal>`), and the quiz offers three
  animals.
- Around the world (`lib/src/features/effects/catalog/builtin_world.dart`):
  six built-in stories (collection `Around the world`) whose narration
  lives in `read_along.dart`; their Siri intents are generated by
  `tool/gen_ios_intents.py` from the `effectName…` keys.
- My tune (`lib/src/features/music_box/my_tune.dart`): a tune is the
  piano's keys and their gaps, encoded as text and kept in
  `PreferencesController.myTunes` (fifty at most); `TuneLink`
  (`lumifx://app/tune?n=&d=`) brings a shared one in, once a grown-up
  agrees and never in place of one with the same name.
- Sing and colour (`lib/src/features/music/sing_colour*.dart`): `PitchWatch`
  finds the pitch by YIN over 1024-sample windows, maps MIDI 40–84 to hues
  0–280° and brightens a held note over two seconds; each reading is a
  `playback.flash` over a night-blue background effect, so the lamps follow
  the voice note by note. The microphone stops when the screen leaves.
- Weekly report (`lib/src/features/routines/weekly_report*.dart`):
  `PlaybackController.startBedtime` and the ritual's guardian light note
  the time in `PreferencesController.recordBedtime` (one per evening,
  sixty per child; an evening runs from noon to noon). The report reads
  the stars' `yyyy-mm-dd:` keys for the week from Monday.

### Round 12 notes

- Light health check (`lib/src/core/hue/hue_health*.dart`): the older
  API's `/lights` gives `state.reachable`, `swupdate.state` and the
  firmware, `/config`'s `swupdate2.state` the bridge's update; the newer
  API's `zigbee_connectivity` (matched by MAC address to the light's
  `uniqueid`) gives a poor link. A bridge without it still reports the
  rest.
- Automations calendar (`lib/src/features/house/automations_calendar*.dart`):
  `loadCalendar` reads every kind of routine the app knows (each part
  that fails is left out) into `CalendarEntry`s with the client call that
  pauses or resumes them; entries without days run once.
- Scene from a sentence (`lib/src/features/library/sentence_scene.dart`):
  about twenty-five things, each a palette, an optional motion and its
  word beginnings in the eight languages (Japanese found anywhere in the
  sentence). Each word takes the thing with the longest matching
  beginning; stems of three letters or less count only as whole words.
  Colours are taken in turns from the things named, in order.
- Light board (`lib/src/features/board/light_board*.dart`): positions
  come from the entertainment areas' service locations (seen from
  above), other lamps sit on a ring; each lamp gets one
  `HueLightCommand.forLight` when its paint changes, so dragging stays
  within the bridge's rate.

### Round 13 notes

- Treasure hunt (`lib/src/features/fun/treasure_hunt*.dart`): riddles by
  Hue room type (`RoomKind`), or by the room's name; the hint and the
  found colour go to the room's `grouped_light`. A motion sensor counts
  when its name contains the room's name; a sticker with
  `lumifx://app/go/treasure-hunt` tapped while the hunt is open reaches it
  through `TreasureHunt.stickerTaps` (`LinkHandler._screen`). Nothing counts
  in the first 2 s of a clue. The lamps of the rooms are read at the start
  and put back when the gold ends or the page closes.
- Family quiz (`lib/src/features/fun/family_quiz*.dart`): questions are
  made on the phone from the app's own words (farm sounds, colour words,
  paint mixes, numbers), so they are right in every language; a dim
  studio effect plays between questions so `playback.flash` can show the
  team that buzzed.
- Dream diary (`lib/src/features/bedtime/dream_diary*.dart`): colours
  from `sceneFromSentence`, a dreamy palette when no word is known; the
  voice is a `VoiceRecordings` file under `dream-<id>`, dropped when the
  dream is not kept or is deleted; dreams are kept per child (60 each).
- Lights before appointments (`lib/src/core/calendar/`,
  `lib/src/features/house/calendar_lights*.dart`): a small channel,
  `com.lumifx/calendar` (CalendarChannel.kt, `CalendarBridge` in
  AppDelegate.swift), reads the next day's appointments; `CalendarLightsSync`
  replaces this phone's one-time `cal<phone>` schedules (at most eight,
  named "LumiFX calendar", no titles; `PreferencesController.phoneId`, a
  random mark, tells the family's phones apart) when the bridge connects, the settings
  change or the app comes back, at most every five minutes.
- Several bridges (`BridgeController.otherBridges`, `switchTo`): the
  others are kept in the keychain next to the bridge in use
  (`CredentialStore.loadOthers`/`saveOthers`); pairing a new one keeps the
  old, forgetting falls back to another. Rooms, scenes and routines
  belong to the bridge in use.

### Round 14 notes

- Light alerts for sounds (`lib/src/features/alerts/`): `SoundWatch` looks
  at 2048-sample windows (FFT, Hann window): a pure tone at 0.4–2.2 kHz is
  a chime, a voiced sound with a 250–750 Hz fundamental and two harmonics a
  cry. Runs of the same kind become segments: two notes a third to a fifth
  apart are a doorbell, three bursts in 12 s a baby crying; each sound rests
  30 s after it is told. Smoke and gas alarms are left out on purpose ("What
  LumiFX never does"), and a test keeps them from being taken for a doorbell.
  The alert effect flashes at most twice a second.
- Pages on the home Wi-Fi (`lib/src/core/net/home_page_server.dart`):
  `HomePageServer` is a `dart:io` HttpServer bound to the phone's private
  IPv4 address while a screen is open; every request carries the six-digit
  code, a phone that gets it wrong 20 times is not listened to any more,
  and a content security policy lets nothing in from elsewhere.
- Quiz on everyone's phone (`lib/src/features/fun/quiz_phones.dart`): each
  player's browser keeps a web socket open and only draws what it is told
  (`QuizView`), so the rules and the words stay in the app. Round trips are
  measured every 2 s: a buzz counts from when it left the phone, and the
  decision waits (80 ms at most) as long as a further phone's could still be
  on its way. A phone that drops comes back by a key of its own.
- Stories on TV (`lib/src/features/story_tv/`): `StoryTv` belongs to the
  app, not to its page, so it stays on while a story is chosen, and turns
  itself off after half an hour with nothing playing. It serves a page
  written for televisions ten years old (ES5, no modern CSS), which gets
  over a web socket the line being told, the name of its picture and, eight
  times a second, what the lamps show. `StoryPictures` picks the picture of
  each line (`LightMotif`), lit with the colours of the events under it, and
  draws it as a PNG when a television asks for it. Google Cast
  (`lib/src/core/cast/`) is spoken without a plugin: TLS to port 8009,
  length-prefixed protocol buffers, the default media receiver; since that
  only shows pictures, the words are drawn on them. A device's certificate
  is its own and cannot be checked: only addresses of pictures go through.
- Lamps of other makers (`lib/src/core/lamps/`, `lib/src/features/lamps/`):
  a `LampLink` for each maker's local protocol, with no cloud and no plugin.
  WiZ: JSON over UDP 38899; its newest firmware takes only commands signed
  with a key from the WiZ app (HMAC-SHA256). LIFX: its binary packets over
  UDP 56700. Nanoleaf: HTTP on 16021 for the key, the layout and the state,
  then colours streamed over UDP 60222. `NetworkLampFinder` asks every
  address of the phone's /24 (iOS lets an app broadcast only with an
  entitlement) and looks for Nanoleaf by Bonjour. A `LampSession` is open
  while an effect plays: it reads each lamp's own light, sends to each at the
  pace it can take, looks for one that went silent (its address may have
  changed) and puts everything back. To the effect engine a lamp is one more
  slot (`lamp:<maker>:<serial>`, `#n` for each part of a set of panels), and
  `JoinedLightOutput` sends the bridge only what is the bridge's. Each kind
  of light has a delay of its own: the player aims ahead by the slowest that
  plays, and `HeldFrames` keeps what goes to the others for the difference
  (250 ms at most), so that a flash is one in the whole room. The keys are in
  the secure storage and never in a backup.
- Hue lamps with Bluetooth (`hue_bluetooth.dart`, same folder): one more
  `LampLink`, with no bridge. Philips does not publish the protocol; it is as
  the open-source HueBLE library reads it (its known commands are our tests).
  A lamp calls out service `fe0f`; paired, it takes everything in one write
  to `932c32bd-0007-…` (kind, length, value: on, brightness, white or colour,
  time to take, own effect), or one characteristic at a time on older ones.
  Its number (`97fe6561-0001`) and its name (`-0003`) are in the service it
  calls out, not in one of their own; the phone asks for each value where
  the lamp has said it is.
  Smart plugs, which have no brightness, are turned away. `BleRadio` is all
  the app wants of Bluetooth, so that tests run on lamps that are not there;
  `PhoneBleRadio` is the only file that knows the `universal_ble` plugin.
  Lamps are connected one after the other, each with one try before anyone's
  second and those there the last time first, so that one that is off holds
  up nobody. While the app is looked at, `keep` holds up to five of them
  ready (for ten minutes since they were last played on, and without ever
  asking the user anything); out of sight, `rest` lets go of them at once,
  or as soon as the effect that plays on is over. They are sent one command
  at a time, always the newest frame, and every eight seconds what has not
  changed: one that was off at the wall comes back with a light of its own,
  and does not say so. One that is not there is tried every half a minute
  while the others play. At the end what is still on its way is dropped
  (`_ending`), and putting back is tried twice, for at most four seconds.
  The phone's own Bluetooth being off or not allowed is a `BluetoothClosed`,
  never a silent lamp; when other lights play all the same, it is said once. Until Android 11 a search finds nothing
  with the phone's location off (`BleState.blind`), and nothing at all goes
  without the location permission (`BleState.unlocated`): both told by
  `NearbyChannel.kt`. A lamp only lets
  itself be paired after "Make discoverable" in the Hue app or a reset:
  Android pairs when asked, an iPhone by itself at the first protected read.
  The phone's pairing is undone only for a lamp that says no (`BleRefused`),
  and twice where it may be a hiccup (Android's error 137): the Hue app uses
  the same one. A lamp the Hue app is connected with may not call out: an
  iPhone tells of those by their service, Android by their name.
  The address is the phone's own name for the lamp, so a lamp is known by its
  Zigbee number (after a reset it has another address), and one restored
  from a backup on another phone is found by the search, as the phone is not
  paired with it, added again and keeps its name and room. The problem
  report gets the model, the software, the step that failed and the number
  the phone gives the error.
- Remote for guests (`lib/src/features/guests/`): `GuestRemote` is such a
  page; picks are
  checked against the safe list (scenes without rapid flashes, the colour
  words' colours) and spaced 1.5 s apart.
- Family in sync (`lib/src/features/family/`): the bridge has no room for
  an app's data (its free text fields hold 16 to 64 characters), so phones
  swap over a TCP socket on the home Wi-Fi, after a
  `lumifx://app/sync?h=&p=&c=` link or the address and the ten-character
  code typed. `LUMIFX-SYNC/2`: each side sends a random number, the joiner
  proves it knows the code (HMAC), then the host does, and only then are
  the two bundles sent, sealed with AES-256-GCM under a key made from the
  code and both numbers (PBKDF2). The code itself is never sent, so a
  phone that only pretends to be the host gets nothing. Only private addresses are joined
  (`FamilySync.isHome`), the dialog says what is sent and where, and the
  host stops after five wrong codes. `FamilyBundle.merge` settles an item
  both phones have the same way on both: the later change wins, and one
  deleted after its last change stays deleted. The times are kept by
  `PreferencesController` (`familyTimes`, `familyGone`, keys such as
  `scene:<id>`), stamped in `_changed` for whatever differs from the last
  look. Children match by `uid`, or by name when each phone made its own
  profile; one removed on a phone stays on the others, with their stars.
- Leaving and coming home (`lib/src/features/house/home_away*.dart`,
  `lib/src/core/home_away_platform.dart`, HomeAway.kt, `HomeAwayBridge` in
  AppDelegate.swift): a proximity alert (Android, re-set after a restart)
  or region monitoring (iOS) around home; crossing it, the native code
  sets the phone's own `CLIPPresence` sensor (model `LumiFXPresence`) and,
  leaving, switches group 0 off unless another LumiFX sensor or a Hue app
  `Geofence` sensor says home; coming home with the Daylight sensor dark,
  it lights the chosen room. `leftHome`/`cameHome` in Dart describe the
  same steps (and are what the tests check). The bridge key is kept with
  the Android keystore / iOS keychain, the certificate pinned. The settings
  carry the `bridgeId` of that home: with another home's bridge in use,
  its credentials are taken from `otherBridges`. Android remembers whether
  the phone was in the circle, so an alert set again (app opened, phone
  restarted) is not a homecoming; a crossing the bridge did not hear is
  told by `HomeAwayJob` once on an unmetered network, leaving only within
  five minutes and the hall light within fifteen. iOS tries four times in
  the half minute it gives. Leaving needs the home Wi-Fi to reach the
  circle: the Hue remote API would be the only way around that.
- On the watch: the playback notification's Next favourite and Bedtime
  actions (shown on Wear OS) come back as `action` on
  `com.lumifx/background`; see `docs/WATCH.md`.

### Round 15 notes

- The home as the user wants it: every place to go is one `AppFeature` in
  `lib/src/features/home/app_features.dart` (stable id, group, icon, words
  from the localisations, screen, what it needs). The home, Parties and
  games, `HomeCustomizeScreen` and the search all read that list, so a new
  screen is added there once. `PreferencesController.homePinned` (at most
  12, in order) come first on the home; `homeHidden` are left out of the
  lists but still found by `searchFeatures`, which also looks at what is
  inside a screen (`contents`: night path is in Around the house).

- Backup (`lib/src/features/backup/`): `BackupFile` writes one file, an
  entry at a time in another isolate (so an hour of recordings need not fit
  in memory): a header, `lumifx.json` (zlib), one entry for each recording
  and an `end` entry with their number, which tells a file cut short. With
  a password each entry is ChaCha20-Poly1305, its number the nonce, the key
  from PBKDF2-HMAC-SHA256 with the file's own salt (AES-GCM in pure Dart
  manages about 1 MB/s, this 25). Recordings are unpacked beside the
  others and take their place in one rename, undone if the preferences
  that go with them cannot be written (`VoiceRecordings.replaceAll`,
  `PreferencesController.restoreAll`): all is back, or nothing changed.
  An app closed halfway is put right at its next launch. Files go in and
  out through
  `PhoneFiles` (`com.lumifx/files`: FilesChannel.kt, `FilesBridge` in
  AppDelegate.swift), the system's own picker, so no storage permission.

- Guided timing (`lib/src/features/settings/sound_timing*.dart`): ten taps
  along with a tick every 1.2 s, then ten with a flash; the first two of
  each are warm-up. `BeatTaps` takes the median of the others after the
  beat, by `PlaybackController.position` (the clock the tune sets), so the
  screen's own delay and the person's habit of tapping early are in both
  and cancel out: the difference is `soundDelay`. Taps further than 90 ms
  from the middle on the whole are asked for again. Then both play
  together, with two buttons that move the delay by 40 ms. Leaving before
  the end puts the old delay back.

- Problem report (`lib/src/core/problems.dart`,
  `lib/src/features/settings/problem_report*.dart`): where the app goes on
  after an error it calls `noteProblem(area, error)` instead of
  `debugPrint`; `watchForProblems` adds the uncaught ones. `ProblemLog`
  keeps the last 30 in memory, with the error's type, its number and a
  line of ours, never its message, which may hold an address or a path.
  `ProblemReport` takes only kinds and numbers, and a test looks for names
  and keys in it. `appVersion` must match pubspec.yaml (tested); releases
  pass `LUMIFX_BUILD`.

- Doors and windows (`lib/src/core/hue/hue_contact.dart`,
  `lib/src/features/house/door*.dart`): the `contact` resource exists
  only in the v2 API, so unlike the night path no rule on the bridge can
  use it, and `DoorWatch` does the work while LumiFX is open: it listens
  only when there is a `DoorRule` or a screen `look`s. It listens first,
  then asks what is open, so nothing between is missed. A welcome lights
  the room only if `grouped_light` says it is off. A door left open is
  told of once: an amber `flash` over what plays, else `breathe` on the
  rooms with a lamp on, never where it is dark. In the treasure hunt a
  contact sensor can be the box to open at the end.

- Control from anywhere (`lib/src/core/hue/hue_remote.dart`,
  `lib/src/features/bridge/remote_*.dart`): see REMOTE.md.
  `BridgeController.client` is the remote one while `isAway`; code that
  sends many commands a second must check it.

- Watch apps (WATCH.md): `ShortcutsBridge` publishes up to twelve
  favourites through `HomeWidgets.update`; the native side hands them to the
  widget and to the watch (`Watch.kt`, `WatchBridge` in AppDelegate.swift).
  A tap on the watch comes back as a `lumifx://app/…` link, pushed on the
  navigation channel only if the app can act on it now: open, or playing
  with the screen off.
- iOS extensions (widget, watch) are not in the committed Xcode project:
  `tool/add_ios_targets.rb` adds them in CI, and in a release only when
  their profiles are there.

### Round 21 notes: the full audit

- Starting an effect takes a moment: `PlaybackController._starting` is
  awaited by a bedtime, a playlist or a room chosen meanwhile, and Play
  before the bridge has answered asks it first instead of showing a preview.
- If the phone ends the app in the middle of an effect, the lights stay as
  they were at that instant. What they were before is kept with the
  preferences (on the phone only, `$_key.lights`, never in the backup) while
  an effect plays; at the next start, within 12 hours, a notice offers to put
  them back (`takeLightsLeft`, `putLightsBack`).
- Preferences are written when the finger stops: changes that come while a
  write is under way go together in the next one (`_changes`, `_written`).
- `UnsavedGuard` (`lib/src/features/common/unsaved_guard.dart`) asks before
  Back loses a story, a scene, a playlist or a dream: it compares what is
  written now with what there was when the page opened.
- The night light screen goes through `FlashGuard` and `softenFrames` like
  the lamps, at 20 frames a second.
- `setSleepTimer(once: true)` is a timer of the light that plays (the
  guardian light), gone when it stops; the others last until changed.
- An area of the Hue app or of another program that is already streaming is
  "in use": it is never stopped, and one taken over while playing is told.
- `colourNameOf` names any colour for screen readers, next to the number of
  the swatch.
- `Announced` (`lib/src/features/common/announced.dart`) makes words a live
  region only while the app's own voice is not saying them (`spoken`): use it
  for every line that is also read aloud. `inkOn` gives the colour of words
  on a lamp's colour.
- `PlaybackController.fellAsleep` is true from the end of a sleep timer to
  the next start: the night light goes black on it. `letScreenRest` lets the
  phone's screen go off where the effect goes on without it (the player,
  after ten minutes without a touch).
- A pause with no sleep timer keeps the Android service for half an hour.
- `test/widget/kept_promises_test.dart` guards what is easy to lose without
  noticing: the microphone in the background, links in kids mode, the
  screen's lock, one voice at a time.

### Lights in time with sound

The sound is the clock and the lights follow it; every known delay is made
up for by sending the light earlier.

- Lamps: `LightOutput.latency` is what a frame takes to be seen (REST: the
  bridge's average answer time, at most 260 ms, plus 40 ms of Zigbee;
  streaming: 50 ms). `EffectPlayer` renders that far ahead of `position`
  (`lead`). Rooms tick every 40 ms; slow drifts leave
  `RateLimitedLightOutput.reserve` commands of the burst of 4 unspent, so
  three or four lamps flash together. A `magic_flash` peaks within 120 ms
  however long it is.
- Voice: `Speaker.speak` and `VoicePlayer.play` report `onStart` and
  `onDone`; `startDelay` is learned from each line said (`LearnedDelay`).
  `ReadAloud` starts a line that much early, holds the story
  (`EffectPlayer.holdAt`) an instant before the line until its first word
  is heard, and does not go on to the next line, nor end the story, while
  one is still being told. The background drifts on meanwhile (`idle`).
  Limits: 2.5 s for a voice to start (one that never reports is not waited
  for again), 20 s for a line (33 s for a recorded one). A line cut short by
  a pause is told again on resume. Breathing, games, Pomodoro, birthdays, tunes
  and `gen:rt:` effects are never held (`narrationLeads`).
- Words and lights mean the same: a line whose light belongs to a later
  sentence ("Oh no, the wrong ingredient! Crackle! Flash!") has its beats in
  `storyBeats` (`PathPart.beats`, `Tale.beats`): the second each further
  sentence is said. `spokenLinesOf` cuts the line there for the voice, and
  each sentence is held for like a line; the caption still shows it whole.
  Cut lines have as many sentences in every language (put a `…` where the
  light changes). A light the words name never has a `chance`, and the
  first strike of `lightning` and first flash of `surprise` come at once.
  No line is told in silence: each has an event at its second, except the
  few listed in the test (a pause, or the fact at the end).
  `story_words_and_lights_test.dart` checks all of it.
- A new built-in story needs: its effect in `catalog/` (`builtin_tales.dart`
  has the classic tales and the `Sweet Dreams` ones, which Bedtime lists
  first), its `effectName`, `effectDescription` and `narration` keys in the
  eight ARB files, the entries in `app_text.dart`, `storyNarration`,
  `storyBeats` and, for a sound, `soundscape.dart`; then `flutter gen-l10n`
  and `python3 tool/gen_ios_intents.py`.
- Tunes: `PlaybackController._followTune` holds the lights until the sound
  plays, then compares with `SoundPlayer.melodyPosition` every 400 ms:
  half of a drift over 20 ms is corrected, all of it over 150 ms.
- Music Sync: with at least five beats agreeing within 8 %, `beatPeriod`
  is known and `AudioFeatures.ahead` foretells one beat, by the lamps'
  latency plus 35 ms of hearing. Irregular music is followed, not foretold.
- `PreferencesController.soundDelay` (Settings, -200 to 600 ms) is the
  speaker's own delay, which phones do not report for Bluetooth: it is
  taken off the lead. The microphone hears the late sound itself, so it
  does not apply there; for the phone's own audio a negative lead looks
  back in `MusicSyncController`.
- Lights that answer a tap with a word change over
  `PlaybackController.answer` (250 ms) instead of 1.5 s.

