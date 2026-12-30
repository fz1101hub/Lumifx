# QA checklist (on a real phone with a Hue Bridge)

Automated tests cover the engine, the Hue client and the screens with fake
bridges. These are the things only a real bridge, real lights and a real
phone can confirm. Run through the list on an internal-testing / TestFlight
build before every store release.

## Pairing

- [ ] First launch: the home shows "Connect your Hue Bridge"; opening it
      finds the bridge within ~5 s (iOS asks for local network access
      first; allow it).
- [ ] Pairing waits for the bridge button, counts down, and succeeds after
      pressing it. Cancelling works. Letting it time out shows the message.
- [ ] Manual IP entry: a wrong address shows "No Hue Bridge found"; the
      right one pairs.
- [ ] Kill the app and reopen it: the bridge is still connected, lights
      and rooms load.
- [ ] Settings › Forget this bridge asks for confirmation and returns to
      the unpaired state.

## Rooms & zones

- [ ] Every room and zone lists the right light count.
- [ ] Switch and brightness slider change the real lights, and the state
      shown matches the Hue app after pull-to-refresh.
- [ ] Every room shows its Hue scenes as chips; tapping one shows it on
      the lights and the chip becomes selected after the refresh.

## Playing effects on a room (REST)

- [ ] Preview only: the virtual lamps animate; no light changes.
- [ ] A room with colour bulbs: Ocean plays smoothly (no stutter, ~10
      updates/s shared across lights); Emerald Trickster shows the golden
      flash and the travelling green.
- [ ] A room with a white-ambiance bulb: it follows brightness and warm/cool
      changes and never stops responding (no rejected commands).
- [ ] A room containing a smart plug: the plug is ignored and the other
      lights play.
- [ ] Android: with an effect playing, press Back on the home: the app goes
      away as with the home gesture, the lights play on, and opening it
      again shows the effect still playing.
- [ ] iPhone: with an effect playing, close the app from the app switcher
      and open it again: the effect is gone from the lock screen.
- [ ] "Lights to play on": untick a lamp; it stays as it was while the
      others play, also after Stop and Play; the last lamp cannot be
      unticked; the choice survives a restart.
- [ ] Brightness / intensity / speed sliders take effect while playing.
- [ ] Aurora › "Rose & gold" changes the colours at once while playing
      and is still selected after reopening the effect.
- [ ] Halloween: Vampire's Castle on an entertainment area (footsteps
      coming closer, lightning, crimson flash); Trick or Treat on a room.
- [ ] First Play on Thunderstorm shows the "Flashing lights" warning once;
      "Soften flashes" turns the strikes into soft pulses (also as a switch
      in Settings); Ocean never shows the warning.
- [ ] Pause then Play resumes without a jump; Stop puts every light back
      to its previous colour and brightness within ~2 s (check against
      the Hue app). Turn "Restore lights" off in Settings and check they
      stay as the effect left them.
- [ ] Settings › Keep playing with the screen off switched off: lock the
      phone while playing; the effect stops cleanly and lights are
      restored; unlocking shows the Play button. Switched on (as it comes
      on Android) it goes on: see "Screen off" below.
- [ ] Sleep timer: set 15 min on Fireplace; the button shows the minutes
      left; at the end the effect fades over ~20 s and the lights switch
      off (not back to their previous state), on a room and on an
      entertainment area alike.
- [ ] Screen stays on while an effect plays. On Android, with Keep playing
      with the screen off, the player lets it go off after ten minutes
      without a touch, and the lights go on.
- [ ] On Android pause an effect with no sleep timer and leave the phone
      half an hour: the notification goes away by itself; Play brings both
      back.

## Entertainment streaming

- [ ] Settings › Entertainment streaming › New area: capable lights are
      listed, plugs are not; drag lights on the map; Save creates the area
      (visible in the Hue app too).
- [ ] Edit an area: positions come back where they were saved; Delete asks
      for confirmation.
- [ ] Player › choose the area: Thunderstorm shows crisp lightning strikes
      on the chosen lights; Disco pulses sharply on the beat; no visible
      lag or dropped frames.
- [ ] Leave the player while streaming: the area is released (the Hue
      app no longer shows it as in use).
- [ ] Start streaming from the Hue app (or Hue Sync) to the same area while
      LumiFX plays: LumiFX stops and shows "Streaming stopped by the
      bridge".
- [ ] Pause while streaming: lights hold the last frame and the stream
      stays open; Play resumes.

## Follow the Song (not yet tried on a real phone)

- [ ] Android: Interactive › Follow the Song › Play with Spotify playing:
      the card asks for access; Allow opens Android's page; back in LumiFX
      the title, artist and cover appear within 2 s and the lights take the
      cover's colours. The same with Apple Music, YouTube Music, Deezer,
      Amazon Music and a podcast app.
- [ ] Switch "Light up the words" on: "N words to light up" appears. With
      "Have You Ever Seen the Rain", "Thunder" or "Nel blu dipinto di blu"
      the light comes on the word, not before or after; Sooner and Later
      move it. With a Bluetooth speaker, after setting its delay in
      Settings, too.
- [ ] Pause the song: the lights calm down; resume: they go on from there.
      Drag the song forward and back: nothing sung in between lights up,
      and what comes after does. Skip three songs quickly: only the last is
      looked for.
- [ ] An Italian, a German and a Japanese song: words are found. An
      instrumental piece: "No timed words", rhythm and colours only.
- [ ] Denied words stay dark: "Ain't No Sunshine" does not light the sun at
      "ain't no sunshine"; what is sung for real does.
- [ ] The card says how the song sounds ("Sounds cheerful", "sad",
      "romantic", "energetic") and the lights follow: warm and quick, blue
      and slow, rose and soft, red-violet and fast, always with the
      cover's colours among them. A sad verse before a lively chorus
      changes within a second or so, without a jump. It is an estimate:
      note the songs where it is plainly wrong.
- [ ] A song whose cover is all of one colour, or black and white: the
      lights start with it, then take on more colours little by little, all
      of them at the first chorus (or after 1:15 without words), and the
      dots on the card grow with them. A colourful cover keeps its own.
- [ ] Refuse the microphone: the lights follow the colours and the words,
      the card says the rhythm cannot be heard.
- [ ] Aeroplane mode: "cannot be looked for right now"; back online, the
      next song is found.
- [ ] Turning notification access on for this does not make any lamp flash
      for notifications (Notification lights stay off until chosen).
- [ ] iPhone, Music app: the permission text is in the phone's language;
      title, cover and position follow, also after moving in the song.
- [ ] iPhone, Spotify playing on the iPhone or a speaker, "Recognise songs
      by ear" on: the song appears within about 10 s and the words are in
      time within a second; the next song is recognised within about 30 s.
      Without the ShazamKit service on the App ID: "not answering".
- [ ] iPhone: starting the effect leaves the music where it plays (phone
      speaker, Bluetooth speaker, AirPlay), at the same volume, never in
      the earpiece.

## Music Sync

- [ ] First start asks for microphone permission with the explanatory text.
      Deny it: the message explains and nothing plays. Allow it in system
      settings and try again.
- [ ] With music playing in the room: the beat light blinks on the beat,
      the BPM is roughly right after a few seconds, Beat Pulse flashes on
      beats, Spectrum shows bass on the left lights.
- [ ] Quiet room: the lights stay near the dim floor, no random flashes.
- [ ] Sensitivity slider changes the response.
- [ ] Pause releases the microphone (the system indicator disappears).
- [ ] Music playing from Spotify/Apple Music on the same phone keeps
      playing when Music Sync starts (no pause, no volume drop), on both
      platforms, with the phone speaker and with a Bluetooth speaker (the
      speaker must stay in high-quality A2DP, not switch to the call
      profile).
- [ ] A phone call during Music Sync: on iOS the lights follow the music
      again by themselves after the call; on Android the capture continues.
      If the microphone is lost for good (another app takes it), the app
      says so and Stop then Play recovers.

### Music Sync, phone audio (Android 10+ only; not yet verified on a device)

- [ ] Settings shows "Music Sync source" on Android 10+ and not on iOS or
      Android 9.
- [ ] Choose "This phone's audio", play Beat Pulse: Android's "Start
      recording or casting?" dialog appears; Cancel shows the explanation
      and nothing plays; Start now shows the "Music Sync is on"
      notification and the lights follow YouTube / a local music file /
      a game played on the phone, with the phone speaker, wired and
      Bluetooth headphones.
- [ ] An app that blocks capture (try Spotify, Apple Music, Deezer, Amazon
      Music, YouTube Music and note which do): within about 10 s a message
      says so, and "Use the microphone" makes the lights follow at once.
      With the music paused, no message.
- [ ] Pause and Stop remove the notification; ending it from the system
      (the cast/record chip in the status bar) shows the "capture stopped"
      message, and Stop then Play asks for consent again.
- [ ] On Android 14+, the consent is asked on every Play (Android no
      longer reuses it).
- [ ] Switching the source in Settings while an effect plays moves to the
      new source without stopping the lights.
- [ ] Notification is in the phone's language (eight languages). On
      Android 13+ it is only visible when LumiFX may post notifications
      (asked the first time something plays in the background; the capture
      works either way).

## Network edge cases

- [ ] Wi-Fi off: the home banner says the bridge is not reachable; Retry
      works after turning Wi-Fi on.
- [ ] Change the bridge's IP address (router DHCP reservation or reboot):
      the app finds it again by itself on the next refresh.
- [ ] Bridge with an old firmware (no CLIP v2): the message asks for an
      update.

## Home-screen shortcuts

- [ ] Long-press the app icon (Android) / 3D-touch it (iOS): the
      favourites appear as shortcuts (the recently played effects when
      there are no favourites), in the phone's language; tapping one
      opens the player for that effect, both with the app closed and
      with it in the background.

## Continuous playback, playlists, own scenes

- [ ] Play Ocean on a room, go back to the home: the mini-player shows
      Ocean and the room; pause, stop and opening the player from it work.
- [ ] Open Sunset while Ocean plays: the note says Ocean plays; Play
      cross-fades the real lights to Sunset (no flash back to the original
      colours in between).
- [ ] A playlist of three effects at 1 minute each moves on by itself,
      pauses its clock while paused, and the skip button works. Shuffle
      never repeats an effect twice in a row.
- [ ] Make a scene of your own with four colours and Flickering: the
      preview and the real lights match; edit it while it plays and the
      lights follow; delete it and it disappears from favourites and
      playlists.
- [ ] Save as Hue scene while Aurora plays on a room: the scene appears in
      the Hue app and in Rooms & zones, and recalling it from the Hue app
      shows the same colours.
- [ ] Lock the phone while a playlist plays: it stops or goes on as a
      single effect does with the same setting.

## Screen off, routines, sharing, gradients, night light

- [ ] Android: play Ocean on a room and lock the phone: the lights keep
      moving for at least 10 minutes; the notification names the effect and
      room; its Stop stops the effect and puts the lights back. Android 13+
      asks once for notification access. Music Sync (microphone) keeps
      reacting with the screen off. Settings › "Keep playing with the
      screen off" off: locking stops the effect again.
- [ ] Save Aurora as a Hue scene with "Keep moving": recalled from the Hue
      app (and from Rooms & zones) it drifts through Aurora's colours.
- [ ] Wake-up & bedtime: create a wake-up for 3 minutes from now with a
      5 minute fade and sunrise colours: the lights brighten by themselves
      with the phone off; it appears in the Hue app's automations. Same for
      a bedtime routine (the go-to-sleep configuration is untested on a real
      bridge: if the bridge refuses it, note the error shown). Switching a
      routine off and deleting it work in both apps.
- [ ] Share a scene by QR code: another phone's camera opens LumiFX, which
      asks, then adds it; a playlist brings its scenes along; "Share or back
      up" in Settings restores everything on a fresh install.
- [ ] A gradient lightstrip in a room: Ocean and Party Chase move along the
      strip; stopping brings back the gradient it had.
- [ ] Night light: soft glows full screen, screen stays on, close returns
      to the player; with the effect playing on lights they follow the lights.
      With a sleep timer it goes black when the lights do, and the phone's
      screen switches off by itself soon after.
- [ ] TalkBack or VoiceOver on, Read aloud on: a story is spoken once, by
      the app's voice; with Read aloud off the screen reader says each line.
- [ ] Between 1 Oct and 2 Nov the home starts with "Halloween is coming";
      between 20 Nov and 6 Jan with "Christmas time".

## This round: sounds, rooms, stories, TV

- [ ] Gentle start: with lights on in warm white, play Ocean: they glide
      into the blues over a couple of seconds instead of jumping. Settings
      can turn it off.
- [ ] Sounds: Fireplace crackles, Ocean has waves, Thunderstorm answers
      lightning with thunder; the volume slider and the switch work; sound
      pauses, switches and stops with the effect; music in another app
      keeps playing underneath (iOS mixes with it, Android without audio
      focus).
- [ ] Several rooms: choose two rooms in "Play on › Several rooms": both
      play, a light in both rooms plays once, stopping restores both.
- [ ] Search: the search icon finds "drago" (Italian) and "Kraken"; the
      kind and collection chips narrow the list.
- [ ] Wall panel on a tablet: time, favourites and every room with its
      switch, brightness and Hue scenes; after two minutes it dims; the
      first touch only wakes it; the screen never locks while it is open.
- [ ] Read-along: Emerald Trickster shows its words, the line changes with
      the golden spark, the switch hides them; TalkBack / VoiceOver read
      each new line.
- [ ] Story editor: Stories › New story, three moments (words only at
      0:00, a spark at 0:05 with words, footsteps at 0:20), save: it is
      first under "My stories", plays on the lights with its words, can be
      added to a playlist, shared by QR to another phone, edited while
      playing (the lights change at once) and deleted.
- [ ] TV Sync (real TV needed): Interactive › TV Sync › Play asks for the
      camera once with the purpose text; with the phone on a table facing
      the TV, the lights take the TV's colours left to right within a
      fraction of a second, on a room and on an entertainment area. Try
      the phone in portrait and in landscape: left stays left. Pause turns
      the camera off (the system indicator disappears); leaving the app
      stops TV Sync and puts the lights back. Refusing the camera shows the
      explanation and nothing plays.

## This round: bedtime, schedules, buttons, voice, holidays

- [ ] Bedtime: Home › Bedtime with Silent Snowfall, 5 min story, 5 min
      glow: the story plays dimmer with its words, after 5 minutes it
      cross-fades to Goodnight Glow, after 10 the lights fade out and stay
      off. The next time the same choices are already set.
- [ ] Schedule: play Ocean on a room, Schedule › in 3 minutes, today only,
      switch off 2 minutes later. With the phone locked the room turns on
      in Ocean's colours and keeps moving (if it stays still, note it: the
      scene is recalled through the bridge's older API), then switches
      off. Wake-up & bedtime lists it; the switch pauses it; delete removes
      it and its scene from the Hue app.
- [ ] Hue buttons: give a dimmer's button 1 Aurora and button 4 Stop, set
      them to do nothing in the Hue app. A short press plays Aurora, again
      stops it; button 4 stops anything. Works with the screen off while an
      effect plays (Android); after reopening the app it still works.
- [ ] Siri (iOS 16+): "Play Fireplace in LumiFX", in Italian "Avvia Camino
      con LumiFX", "Start bedtime in LumiFX", "Stop LumiFX". The phrases
      appear in the Shortcuts app under LumiFX.
- [ ] Google Assistant (Android, app installed from Play internal testing):
      "Open Fireplace in LumiFX", "Apri nanna su LumiFX". If the Assistant
      opens only the app, App Actions may need the app on Play first.
- [ ] Holiday shelves: set the phone's date to 30 Dec (Happy New Year),
      10 Feb (Valentine's Day), the week before Carnival and the week before
      Easter: each shows its story first; nothing in them flashes.

## This round: wake-up light, timers, read aloud, photos, parties, weather

- [ ] Ok-to-wake: Wake-up & bedtime › New ok-to-wake light on a bedroom,
      night glow in 2 minutes, green 3 minutes later, off after 5: with the
      phone off the room turns dim amber, then green, then off. The switch
      pauses it; delete removes its schedules from the bridge.
- [ ] Light timers: Teeth (2 min) on a room: the lamps turn from blue to
      purple one after the other, then a little party and the lights go
      back as they were. Cooking with 5 minutes ends with three soft
      flashes. Leaving the timer screen, the mini player keeps counting.
- [ ] Read aloud: in a story's player switch on Read aloud; each line is
      spoken in the app language as it appears, a little slowly; pause
      stops the voice, resume does not repeat the line. Try Italian and
      Japanese (the voice must be installed on the phone). Music from
      another app keeps playing (iOS mixes, Android queues).
- [ ] Scene from a photo: New scene › From a photo › Choose a photo (iOS
      asks for photos the first time; Android shows its photo picker) and
      Take a photo: the colours change to the photo's; a black-and-white
      photo gives warm whites. Deny the permission: a message explains it.
- [ ] Birthday: Parties and games › Birthday party, name and age 6: six
      sparks light up the candles, the room flickers warm; "Blow out the
      candles" darkens the room for a breath, then confetti and a rainbow
      for 30 s. Again with "Blow on the phone": blowing firmly on the
      microphone blows them out, talking or singing "Happy birthday" does
      not. With Read aloud on, the greeting is spoken with the name.
- [ ] Games: each game for a minute on a room. Red light, green light:
      green, a second of amber, red, random lengths; the phone shows the
      call in big letters. Statues: dancing colours, then icy blue.
      Colour hunt: the colour fills the room, then the lamps go out one by
      one in 10 s. With "Say the calls out loud" the calls are spoken.
- [ ] Weather lights: type your city, pick it, check now and tomorrow
      against a weather site; "Show on the lights" on both. In flight
      mode the screen says it cannot get the weather and Retry works once
      back online. Phone language Italian: city names in Italian. In the
      US region temperatures are in °F.

## This round: games, calm, kids mode, voices, around the house

- [ ] Choose your path: Stories › Choose your path › The Lost Star: the
      buttons appear when the part's words end, the lights keep glowing
      meanwhile; each of the four endings plays once and the lights go
      back. With Read aloud on, the words are spoken.
- [ ] Light memory: the lamps flash each colour clearly (on a room and
      on an entertainment area); a tap lights the lamps at once. Note any
      lag between tap and lamp on REST (rooms).
- [ ] Calm breathing: 1 minute of square breathing; lamps rise for 4 s,
      hold, fall, hold, in step with the circle; the voice guides if on.
- [ ] Pomodoro with 2 rounds: focus colours, three soft flashes at the
      break, greens, then the second round and the party at the end.
- [ ] Advent calendar: set the date to 5 December: doors 1–5 open, 6 says
      when; each surprise plays once. In January after the 6th all lock.
- [ ] How many sleeps: add a countdown a week ahead; the lamps show seven
      golden sparks; on the day, a party.
- [ ] Kids mode: choose four effects, start; back gesture and the
      Android back button do nothing; no mini-player; close and reopen
      the app: still in kids mode; leave with the sum. Try a lumifx://
      link while locked: the effect plays, the screen stays.
- [ ] Your voice: record two lines of a story of your own (iOS asks for
      the microphone), listen, re-record one; play the story with Read
      aloud off: your voice, in time; delete the story: recordings gone.
- [ ] Away mode on two rooms, 2 minutes from now, off 5 minutes later:
      the rooms come on within the random 30 minutes, one 15 minutes
      after the other, and go off; the Hue app shows nothing odd. Pause
      and delete from LumiFX.
- [ ] Night path with a Hue motion sensor (set to do nothing at night in
      the Hue app): at night, walking past turns the room dim amber; it
      goes off 2 minutes after the last movement. Daytime: nothing.
- [ ] Natural light in a room: the Hue app shows the five scenes and the
      smart scene; switched on, the room shows the white of the hour and
      moves on at the next time slot. Delete removes all of them.

## This round: routines, music, stories, games, cinema, NFC, notifications, lock screen

- [ ] Home: the experience cards, then the groups For the family, More
      and (with a bridge) Your home; each new entry below is where this
      list says.
- [ ] Morning and evening (For the family): Choose the steps, untick two
      morning steps; Start shows only the kept pictures. Each tap flashes
      the step's colour and one more lamp fills up; a second tap undoes
      it. The last step plays a party and earns a star; doing it again the
      same day says the star is already yours. The chart shows the last
      seven days (set the date forward a day: a new star can be earned).
- [ ] Lullabies (For the family) on a room: Brahms's Lullaby, 3 times,
      "Then fade out the lights" on: the music box plays from the phone,
      each note lights a lamp (low notes at one end of the room, high at
      the other), three times through, then the lights fade out and stay
      off. Twinkle Twinkle once with the switch off: the lights go back as
      they were. With Settings › Sounds off the screen offers to turn them
      on. Note any lag between notes and lamps on a room (REST) compared
      with an entertainment area.
- [ ] Christmas light show (Parties and games): Jingle Bells, Silent
      Night and We Wish You a Merry Christmas each play once on little
      bells, every note a lamp in red, green or gold over a festive glow.
- [ ] Story maker (For the family, and the card above the Stories list):
      Dragon, Under the sea, A treasure map, name "Sam": five lines in
      turn, each with its lights, then a warm glow that fades; with Read
      aloud on each line is spoken with the name. "Surprise me" changes
      hero, place and adventure and keeps the typed name. In Italian,
      German, French, Spanish and Portuguese read the lines with a girl's
      and a boy's name: nothing in them depends on the hero's gender.
      With the router's internet unplugged it works the same.
- [ ] Count the lights (Parties and games) on a room: the lamps and the
      lamp on screen blink 1 to 3 times in colours, slowly enough to count
      aloud; the right number flashes gold and, with sounds on, the phone
      says it; three right in a row add a number, up to 9; a wrong answer
      shows the same blinks again.
- [ ] Colours in another language: choose Français; a colour turns the
      room that colour and the phone says "rouge"; Quiz: hear a word and
      tap it among four, a wrong tap says it again. Try Japanese and
      Dutch (the voice must be installed on the phone). With sounds off
      the screen says so.
- [ ] Monster spray (For the family): the room goes dim purple with a
      green glint now and then; each Spray! flashes the lamps and one of
      the five monsters goes; then the guardian light, warm and low, set
      to 15 minutes, fades out and switches off at the end. Changing the
      minutes while it is on starts the time again.
- [ ] Cinema mode (More) with "Soft glow during the film" on: Start the
      film dims the room over ~30 s to a faint cool glow; Intermission
      rises in a few seconds to a warm half light; Back to the film dims
      again; End of the film brings the lights back over ~45 s, then the
      room has the colours it had before. Again with the glow off: dark.
      Left on the intermission, after 20 minutes the room goes back by
      itself. Android: lock the phone during the film, the lights stay
      dim. iPhone: the screen stays on; locking it stops the film and the
      lights come back (no sound, as for any silent effect).
- [ ] NFC stickers, Android (More › NFC stickers, NFC on): Write on a
      sticker for Play Fireplace with a blank NTAG213: "Sticker ready".
      With the phone unlocked and LumiFX closed, touch the sticker:
      LumiFX opens and plays Fireplace; the same with LumiFX open on
      another screen. A Start bedtime sticker starts bedtime, a Stop one
      stops and puts the lights back; a playlist sticker plays it.
      Touching with the screen locked does nothing (Android reads NFC
      only when unlocked).
- [ ] NFC edge cases: a locked (read-only) sticker says it is locked; a
      long playlist link on a small sticker says it does not fit; a bank
      or transit card says it cannot hold links; pulling the sticker away
      mid-write says to try again; Cancel stops waiting. NFC off: the
      card says so and Turn on opens the settings, coming back the write
      buttons appear. A phone without NFC explains it and still copies
      links.
- [ ] NFC on iPhone (XS or later): the screen explains the Shortcuts
      app and has no write button. Copy Play Fireplace; Shortcuts ›
      Automation › New Automation › NFC › Scan the sticker › Open URLs
      with the copied link (Run Immediately): touching the sticker opens
      LumiFX and plays Fireplace. Settings › Shortcuts and automations
      lists Start bedtime too.
- [ ] Notification lights, Android (Your home › Notification lights):
      the card says LumiFX only sees which app posted. Allow opens
      Android's notification access page for LumiFX (the list on Android
      10 and older); allow it, accept Android's warning, come back: the
      Allow card is gone. Add a messaging app in green and an e-mail app
      in blue (only launcher apps are listed; search works), choose a
      room; Try it flashes the room (colour lights blink in the colour,
      white lights on and off) and then puts it back.
- [ ] Send a message from another phone: the room flashes green for ~3
      s, then goes back as it was. Three messages within 15 s flash once.
      A music player's ongoing notification, a download in progress and
      an app that was not chosen flash nothing.
- [ ] App closed: swipe LumiFX away from the recent apps, and once after
      restarting the phone: a message still flashes the lights. On phones
      with aggressive battery savers (Xiaomi, Huawei, Samsung's sleeping
      apps) note whether it stops after a while.
- [ ] Quiet hours: set them from now to two minutes later: a message
      inside flashes nothing, one after flashes again. The default
      22:00–07:00 crosses midnight. Quiet hours off: always flashes.
- [ ] Revoke notification access in Android's settings: the screen
      shows Allow again and nothing flashes. The main switch off, or the
      bridge forgotten: nothing flashes. After the bridge changes IP
      address and the app finds it again, flashes work again. A light
      without signalling (an older bulb) breathes instead.
- [ ] iPhone: no Notification lights entry anywhere.
- [ ] Lock screen, iPhone (iOS 16.1+, the widget extension added as in
      `docs/IOS_WIDGET.md`, Settings › "Keep playing with the screen off"
      on, with the iOS text): play Fireplace on a room: the lock screen
      shows Fireplace, the room, its colours and Stop; on an iPhone with
      a Dynamic Island the bulb shows there and a long press shows the
      colours and Stop. Pause in the app: the icon changes; switch to
      Ocean: name and colours update; Stop in the app: it goes away.
- [ ] The lock screen's Stop opens LumiFX (after Face ID or the code),
      which stops the effect and puts the lights back; the Live Activity
      goes away. Preview only (no room): none. Live Activities off for
      LumiFX in iOS Settings, or "Keep playing with the screen off" off:
      none, and playing still works.
- [ ] Locked with sound, iPhone: Lullabies (Brahms, 3 times, fade out)
      on a room with the silent switch on, then lock the phone: the music
      box is heard, the notes keep lighting the lamps to the end and the
      lights fade out. Fireplace with sounds keeps crackling and moving
      for 10 minutes locked; music from another app keeps playing with
      it.
- [ ] Bedtime with the phone locked, iPhone: a story with sounds, then the
      glow: a faint sea is heard, the lights go down and go off by
      themselves. The same with a playlist that comes to a silent effect.
      With Settings › Sounds off, the effect stops when the phone is locked.
- [ ] Android: pause an effect with the sleep timer on and lock the phone:
      the notification stays, and the lights go off when the time comes.
- [ ] While an effect plays on a room, end the app from the phone's settings
      (Force stop) and open it again: it offers to put the lights back, and
      they go back.
- [ ] Locked without sound, iPhone: Aurora (no sounds), or Fireplace
      with Settings › Sounds off, then lock the phone: the effect stops,
      the lights go back and the Live Activity goes away.
- [ ] Kids mode with two chosen effects: a link, an NFC sticker, a Siri
      phrase or a Hue button for one of them plays it; one for another
      effect or a playlist does nothing; Stop and Start bedtime still
      work.
- [ ] Mini-player: start a light timer, a game, a birthday, the story
      maker, a lullaby, the monster spray, cinema mode, a routine and a
      learning game in turn, go back to the home: the mini-player opens
      that feature's own screen, where it is, not the player.

## This round: Morse, hot and cold, piano, profiles, star shop, ritual, Halloween, quick tiles

- [ ] Links to screens: write `lumifx://app/go/ritual` on an NFC sticker
      (NFC stickers › Open the bedtime ritual); touching it opens the
      ritual once (touching again does not stack a second one); in kids
      mode nothing opens. Also `/go/piano`, `/go/star-shop` from an
      automation app.
- [ ] Piano: Record, play five notes with pauses, Stop recording, Play
      it back: the same notes and the same pauses, the same lamps flash.
      Learn a song cancels a recording.
- [ ] Morse › Guess: Flash a letter (the lamps flash one letter), a wrong
      choice says Try again, Flash it again repeats the same letter, the
      right one shows Well done with the code; a new letter each time.
- [ ] Routines › Choose the steps › Add a step "Feed the cat" with a
      picture and colour: it is ticked for that routine, shows in the
      routine with its picture and fills a lamp; untick it; delete it:
      gone from every routine.
- [ ] Story maker › at the end, Save to My stories: it appears under
      Stories › My stories with the same words read along and plays
      again; editable in the story editor.
- [ ] Home: For the family starts with Bedtime ritual; Parties and games
      lists Secret messages, Hot and cold, Light piano and Halloween
      party.
- [ ] Count the lights: answer four right: the score shows "New
      record!"; leave and reopen (and once after restarting the app):
      "Best: 4"; a worse game leaves it. Colours in another language
      (phone not in Dutch): choose Nederlands, leave, restart the app:
      Nederlands is chosen.
- [ ] Notification lights with TalkBack: each colour dot is read by its
      name in the phone's language ("green", "verde"…) and as selected.
- [ ] Quick Settings tiles (Android): open the quick settings panel ›
      edit (pencil), drag "Stop effect" and "Bedtime" in; with the phone
      in Italian they read "Ferma effetto" and "Nanna", in Japanese
      "エフェクト停止" and "おやすみ". Play Ocean on a room, unlocked:
      Stop effect closes the panel, opens LumiFX, stops it and puts the
      lights back. Bedtime starts bedtime with the last choices. Both with
      LumiFX swiped away from the recent apps too.
- [ ] Tiles on a locked phone (PIN or fingerprint set): tapping one asks
      to unlock first, then acts; cancelling the unlock does nothing. Try
      Android 14+ and an older version (the tile opens the app in two
      different ways). In kids mode both tiles still work.
- [ ] Secret messages (Parties and games) on a room, "SOS" in white:
      after a breath the lamps flash three short, three long, three
      short; a dash (~1 s) is clearly longer than a dot (~0.35 s), and
      the pauses between letters and words are visible. The letter being
      sent is lit up on screen with its code. Someone who did not see the
      typing decodes "HI MUM" from the lamps with the alphabet table.
      Note whether short gaps blur on a room (REST) compared with an
      entertainment area. "Café!" sends CAFE; the field stops at 30
      characters; red and blue work as colours.
- [ ] Hot and cold on a room: it starts cold (light blue); eight taps
      on Warmer go through pale blue and yellow to orange and red, each
      step brighter and livelier; the phone speaks only when the word
      changes (Warm, Hot!, Boiling!), not on every tap; Colder down to
      deep blue says "Freezing!". In Italian: "Acqua", "Fuochino",
      "Fuoco!". Settings › Sounds off: no voice, the lights still change.
      Found it! says so and throws confetti of light for ~8 s.
- [ ] Light piano on a room: each key's note sounds at once on the phone
      (note any delay you can hear) and only one lamp flashes, in the
      key's colour: the low C at one end of the room, the high C at the
      other. Quick taps ring on together. Compare the lamp's lag on a
      room (REST) with an entertainment area. Sounds off: no notes, the
      screen offers to turn sounds on, the lamps still flash.
- [ ] Piano › Learn a song › Twinkle Twinkle: the key to play glows; a
      wrong key does not move on; the last note shows "Bravo!". Key names:
      Italian, Spanish and Portuguese Do Re Mi, French Ré, Japanese ドレミ,
      German C D E F G A H C, English and Dutch letters.
- [ ] Child profiles, on a phone updated from the previous build with
      stars and chosen routine steps: Morning and evening still shows
      those stars and only "Add a child". Add "Sam": Sam has the old
      stars and steps. Add "Alex": no stars, all steps; earn a star and
      untick a step for Alex; back to Sam: unchanged. Restart the app:
      the chosen child is still selected. The pencil renames; removing
      Alex asks first and Alex's stars and steps are gone. At six children
      Add disappears. The story maker shows the names as chips; a tap
      fills the hero's name.
- [ ] Star shop (Morning and evening › Star shop): Add a reward asks
      "To go on, type the result of a + b." (not the kids mode words); a
      wrong sum is refused. Add "Ice cream" with a picture, 3 stars. With
      fewer stars the reward says how many more; with enough, Get it asks
      the sum, then the lamps throw a short gold party and only the
      active child's balance drops by 3. A long press removes a reward
      after the sum. Leaving kids mode still asks with its own words.
- [ ] Bedtime ritual, all five steps, Brahms, 15 minutes, a child
      chosen: Start opens the evening routine; finishing it or going back
      continues with the monster spray; closing that plays tonight's
      story with the child's name as hero; when it ends the lullaby plays
      once, then the guardian light fades out over 15 minutes and the
      lights switch off. The monster spray's own guardian timer does not
      cut the story short. Next step skips any step. With only one step
      kept, it cannot be unticked; the choices come back next time.
- [ ] Halloween party with a real Hue motion sensor (set to do nothing
      in the Hue app for the test): the sensor is listed; Start the party
      turns the room dim purple, green and midnight blue with a faint
      green glint now and then. Walk past: within a second or two the
      lamps flash white then green, the phone thunders (sounds on) and
      red eyes glow on one lamp. Walk past again at once: nothing; after
      15 s: another scare. Scare now works at any time.
- [ ] Halloween party edge cases: unplug the bridge for 30 s, plug it
      back: scares on motion come back by themselves. Leave the screen:
      walking past does nothing. Without a motion sensor: the screen says
      none was found and Scare now still works. Nothing flashes fast and
      no flashing warning appears.
- [ ] Mini-player: start Secret messages, Hot and cold, the piano and
      the Halloween party in turn and go back to the home: the
      mini-player opens each one's own screen.

## This round: kids mode games, colour mixing, nap light, more tunes and tales, links

- [ ] Kids mode setup › "Also offer these games": all four ticked at
      first; untick Counting. Start kids mode: big buttons for the light
      piano, colour words and colour mixing above the effects, no
      Counting. Open the piano, play a few keys: no mini-player appears;
      back returns to kids mode, and back again does nothing.
- [ ] Colour mixing (Fun › Colour mixing) on a room: tap yellow; white
      fades (it makes no colour with yellow); tap blue: the lamps glow
      yellow and blue, go dark for a moment, then shine green, over and
      over; "yellow + blue = green" on a green card and the phone says
      "green" (sounds on). In Italian the words are in Italian.
- [ ] Colour mixing quiz: "What do red and white make?" with three
      colours; a wrong one says Try again, the right one plays the mix
      and a new pair comes after a few seconds. Back to the home: the
      mini-player opens Colour mixing.
- [ ] Nap light (For the family): 20 min, Start the nap: the lamps glow
      a faint amber; the screen shows "Green in 20 minutes" counting
      down. After 20 minutes the lamps turn slowly green (about 20 s, no
      flash) and the screen says "Green: time to get up!"; 20 minutes
      later the lamps go back to how they were. Stop ends it at any time.
- [ ] Lullabies: Au clair de la lune is in the list and plays with its
      lights. Light piano › Learn a song: Hot Cross Buns first, then
      Twinkle, Mary Had a Little Lamb, Frère Jacques, Ode to Joy.
- [ ] Story maker: the penguin, the turtle, the jungle, the little
      island, the lost teddy and the sleepy moon are offered; a story with
      each reads well in Italian and Japanese, never depending on the
      hero's gender.
- [ ] Links: `lumifx://app/go/colour-mixing`, `/go/nap`, `/go/morse`,
      `/go/timers` (and the others in the README) open their screens from
      an NFC sticker; in kids mode they do nothing.


## This round: noise light, a tune for teeth, festivals, search

- [ ] Noise light (Parties and games) on a room, Indoor voices, Start
      listening: allow the microphone; the lamps turn green. Talk
      normally: green; shout for a second or two: amber, then red ("Too
      loud!", "Too loud once"); quiet for a few seconds: back to green.
      One clap alone changes nothing. Quiet turns amber sooner, Playtime
      later.
- [ ] Noise light: Stop, or leave the screen: the microphone indicator
      (iOS orange dot / Android green chip) goes away and the lamps go
      back. Deny the microphone: a message says how to allow it.
- [ ] Light timers › Brush your teeth with "A tune while brushing" on and
      sounds on: Twinkle Twinkle plays on the music box for the two
      minutes while the lights count down; switched off: silent.
- [ ] Set the phone's date to 6 November 2026: the home shows "Happy
      Diwali" with Festival of Lights. 5 December 2026: "Happy Hanukkah"
      with Eight Little Lights above "Christmas time". 15 February 2026:
      "Happy Lunar New Year" above "Valentine's Day". Each story reads
      along and aloud in Italian and Japanese and flashes nothing fast.
- [ ] Siri: "Play Eight Little Lights in LumiFX" (and the Italian name in
      Italian) starts it.
- [ ] Search: type "storm": Thunderstorm shows right under the filters;
      the collections scroll sideways in one row.

## This round: remembered choices, more kids games, breathing at bedtime, Repeat after me

- [ ] Nap light: choose 90 min, go back, open it again: 90 min is
      chosen. Noise light: choose Quiet, leave, come back: Quiet. Light
      timers: switch the teeth tune off, leave, come back: still off.
- [ ] Kids mode setup offers eleven activities (piano, play along,
      counting, colour words, colour mixing, light memory, calm breathing,
      feelings, farm, stories that listen, stickers); in kids mode they sit
      in one row that scrolls sideways above the effects; each opens and
      leads only back to kids mode.
- [ ] Bedtime ritual with every step: after the monster spray, "Calm
      breathing" (step 3 of 6): the lamps rise and fall for a minute with
      "Smell the flower… / Blow out the candle…" read along; then the
      story. Unticking Calm breathing skips it. The home subtitle names
      the breathing step.
- [ ] Play a lullaby with "Switch off" on, then start a 20 min nap
      light: the lamps stay amber past the lullaby's length and turn
      green at 20 minutes. Same with the noise light: it keeps going.
- [ ] Noise light while listening: lock the phone or switch apps: the
      microphone indicator goes away and the lamps go back; start an
      effect with a Hue button: the noise light stops listening. No
      mini-player shows on the noise light screen.
- [ ] Light piano › Repeat after me: "Listen…", three notes play with
      their key glowing and lamp flashing; keys tapped meanwhile do
      nothing; "Your turn!": play them back: "Bravo! One more note", then
      a tune of 4 notes; a wrong key: "Oops! Listen again" and the same
      tune plays again. On a phone the keys stay big in every mode; the
      songs to learn scroll sideways.

## This round: teeth timer in the routines, goodnight by name, best tune

- [ ] Morning and evening › Start the morning routine: "Brush your teeth"
      has a timer button; tap it: the two-minute light timer runs (with
      Twinkle if the teeth tune is on). Let it finish and close: the step
      is ticked and the timer button is gone. Stop it early instead: the
      routine's lamps come back and the step is not ticked.
- [ ] Bedtime ritual with a child "Mia" chosen and read aloud on: at the
      guardian light the screen says "Goodnight, Mia!" and the phone says
      it; with no child: "Goodnight!"; read aloud off: nothing is said.
- [ ] Light piano › Repeat after me: after a tune of 3 notes, "Best: 3
      notes" shows next to the length, and stays after leaving and coming
      back.

## This round: story time and tidying up in the routines, Listen first

- [ ] Evening routine: "Story time" has a book button: it opens the story
      maker; tell a story to the end, go back: the step is ticked. Go back
      before the end instead: the step waits.
- [ ] Evening routine: "Tidy the toys" has a timer button: the ten-minute tidy-up
      timer runs; at the end the step is ticked.
- [ ] Light piano › Learn a song › Listen first: the song plays at its own
      pace, each key glowing and its lamp flashing; keys tapped meanwhile
      do nothing; then the lesson starts from the first note.

## This round: what fits now, review fixes

- [ ] At 7:30 the home starts with "Good morning! Ready for the morning
      routine?"; at 19:45 with "It's nearly bedtime: start the ritual?";
      at noon with neither. Each opens its screen.
- [ ] Routine with the bridge unplugged: tap the teeth timer: no timer
      screen claiming the time is up. Tap the timer button twice fast:
      one timer only. With a 30 min sleep timer set in the player, run
      the teeth timer: it is not cut short, and the sleep timer is back
      afterwards.
- [ ] TalkBack / VoiceOver on a routine: double-tapping a step ticks it.

## This round: audit fixes

- [ ] Android 7 or 7.1 (API 24/25), paired: start an effect on a room with
      the screen-off setting on: it plays and the notification shows, no
      crash.
- [ ] Notification lights on, bridge switched off: turn notification
      lights off in the app: a notification no longer flashes anything.
- [ ] Kids mode locked with Goodnight glow hidden: the bedtime link, "Hey
      Siri/Google, bedtime" and a Hue button set to bedtime do nothing.
- [ ] A lullaby with "Then fade out the lights": the whole tune plays,
      then the lights fade and switch off. With the speed slider at 2x
      the tune and its lights still end together.
- [ ] Piano: hold a few notes and press Stop (or switch sounds off): the
      notes stop at once.
- [ ] Read aloud on: change story mid-sentence: the old sentence stops
      and the new story's first one is read.
- [ ] Gradient strip in a room (not an entertainment area), Spectrum on
      music where only the bass stays: the strip's other segments dim.
- [ ] Open your own scene, edit it without playing, save, press Play:
      the edit plays.
- [ ] Away mode, Monday only, two rooms, on 23:50, off 23:45: the second
      room's off is on Wednesday 00:00 in the Hue app's schedules.
- [ ] A playlist starting calm with Thunderstorm later, warning never
      seen: its link asks about flashing lights, then the playlist plays.
- [ ] iPhone: pair, delete the app, install it again: it asks to pair
      with the bridge's button.
- [ ] Scene from a photo, take a photo: nothing is left in the app's
      cache folder afterwards.

## This round: lights in time with speech and music

- [ ] Words and lights: Haunted Manor flashes on every lamp at "Lightning!"
      each time round; Witch's Cauldron stays calm at "Oh no" and flashes
      at "Flash!"; Dinosaur Valley goes red at "A roar!", dark at the
      silence, then the steps get louder. A made-up story with the faded
      rainbow lights each colour as it is said. Try Italian and Japanese.
- [ ] Read aloud, a room (REST) and an area (streaming), Android and
      iPhone: Haunted manor's lightning comes with "Lightning!"; in
      Mischievous ghost no line is late or cut, the lights wait for it.
      Same with a story recorded in your own voice.
- [ ] The very first line after opening the app: the lights wait for it.
- [ ] Set the speed to 3: the story still waits for each line.
- [ ] Pause and resume in the middle of a line: the story goes on.
- [ ] Music box, a tune never played before: the lamps wait, then each
      note lights with its sound, to the last one; again after a pause.
- [ ] Bluetooth speaker: play a tune, move Settings > Lights and sound
      together until they match; it then matches for stories too.
- [ ] Music Sync, a song with a steady beat: after a few seconds the pulse
      is on the beat, not behind; stop the music: at most one more pulse.
- [ ] Farm, colour words: the lamps are the colour while it is said.

## This round: the big ones (round 14)

- [ ] Light alerts: the first time, Start listening asks to accept what it
      is not for; Cancel does not listen. Then play a doorbell and a
      recording of a baby crying near the phone: the lamps flash blue, pink;
      "Stop the lights" stops them; a TV talking does not set them off, nor
      does the test button of a smoke or CO alarm. Leave the screen: the
      microphone stops.
- [ ] Remote for guests: another phone on the Wi-Fi scans the QR code;
      the page lists colours and calm effects; a pick plays at once and
      is listed on the host; an old link (screen closed and opened again)
      says it no longer works.
- [ ] Stories on TV, in a TV's browser (Samsung, LG, Fire TV): type the
      address, then the code; a wrong code asks again. Choose a story: its
      pictures change with the lines, the glow at the bottom follows the
      lamps, nothing stutters. Lock the phone: on Android it goes on; on
      iPhone the TV says the connection is lost and comes back with the app.
- [ ] Stories on TV, on a Chromecast or Google TV: it is listed by its
      name, a Nest speaker is not; the pictures arrive with the words on
      them; opening Netflix on the TV frees it, "Stop" goes back home.
- [ ] Hue lamp with Bluetooth, one alone, no bridge (Settings > Lamps without
      a bridge > Search for Hue lamps): the phone asks for Bluetooth once, the
      lamp is listed within ten seconds. Add, before making it discoverable:
      note whether it pairs all the same (it may, on a phone where the Hue app
      has paired it) or the window with the steps shows. After "Make
      discoverable" in the Hue app, Retry: the phone asks to pair, the lamp
      blinks twice and gets its light back.
- [ ] The same, playing: a story with thunder, a scene, Music Sync, a game.
      Note how late the flashes are against the sound, and whether slow
      changes are smooth. Stop: the lamp gets its own light back, off if it
      was off. Walk out of reach and back, or switch it off at the wall and
      on: it joins in again. Close the app: the Hue app can use the lamp at
      once.
- [ ] The same, what only a lamp can tell: one that was off is put back dark,
      without a flash, and has its own white when it is switched on; changes
      told to take time do take it; after a reset of the lamp, or "forget" in
      the phone's Bluetooth settings, it can be added again (an iPhone may
      want it forgotten there first); the lamp's name in the list is the one
      it has in the Hue app; it is found and added while the Hue app is open
      (Android: also when it has been renamed there), and the Hue app still
      works with it afterwards.
- [ ] The same with Bluetooth switched off, or not allowed: Play and the
      blink button say that, not that the lamp does not answer. Cancel while
      a lamp is being connected: it is not added.
- [ ] The same, opening the app with the lamp on: a few seconds later an
      effect starts with no wait. With the app open and the lamp switched off
      at the wall and on, half a minute later it does again.
- [ ] An Android 11 or older phone with its location off: the search says so,
      "Phone settings" opens the location, and back in the app it searches by
      itself.
- [ ] Lamps with Bluetooth in the same room as Hue lights of the bridge: in a
      story with thunder they flash together (film them in slow motion).
- [ ] The same with two and more lamps, one of whites, one that is off (note
      how late each is with one, two and four of them playing); with
      the screen off (Android and iPhone); after restoring a backup on another
      phone (add the lamp again: name and room stay). If anything fails:
      Settings > Report a problem, and keep the text.
- [ ] Lamps of other makers (Settings > Lamps without a bridge), with real
      ones: a WiZ bulb, a LIFX bulb and Nanoleaf panels are each found within
      five seconds; the button beside each blinks the right one. Panels: hold
      their power button, they are added. A WiZ bulb with the newest firmware
      asks for its key and takes it.
- [ ] The same, playing: Thunderstorm on them alone, then with the Hue lights
      of their room: the flashes come together (note any maker that lags).
      Stop: each goes back to the light it had, one that was off is off.
      Switch a lamp off at the wall while an effect plays and on again: it
      joins in. On iPhone, the question about the local network is asked once.
- [ ] Family quiz with everyone's phone: three phones scan the code (one
      iPhone, one Android, one tablet); names and colours
      match; press together: the first one wins; lock a phone and open it
      again: it finds its place.
- [ ] Family in sync: phone A shares, phone B scans the code with its
      camera and confirms: both have each other's scenes, stories,
      playlists, favourites and children's profiles; syncing again says
      already in sync.
- [ ] Leaving and coming home: set home, allow "Always": walk out of the
      circle with nobody else home: the lights go off (phone locked);
      with another phone home they stay. Come back after dark: the chosen
      room lights up. After restarting the phone it still works. Stop
      watching: the "LumiFX phone" sensor is gone from the bridge.
- [ ] Watch: with an effect playing (screen off setting on), a Wear OS
      watch shows Stop, Next favourite and Bedtime, and each works. With
      the iOS widget extension added, an Apple Watch on watchOS 11 shows
      the effect in the Smart Stack.

## This round: bigger games and the family (round 13)

- [ ] Treasure hunt with the kitchen and a bedroom: the riddle fits the
      room; Light the way makes it glow gold; walking past a motion
      sensor named after the room finds it; a treasure hunt NFC sticker
      also counts; at the end the room sparkles gold and a star is given.
- [ ] Family quiz, 3 teams, children: each question is read aloud; the
      first colour tapped lights the room in it and says the team; Wrong
      keeps that team out of the question; the winners' colour bursts.
- [ ] Dream diary: tell "flying over the sea at night", record the voice,
      save: the room shows blues; the dream is listed with Listen; delete
      it: the recording goes too. Each child sees their own.
- [ ] Lights before appointments: switch on, allow the calendar, an
      appointment in 20 minutes with 10 min chosen: in 10 minutes the
      room glows softly (phone locked). The Hue app shows a "LumiFX
      calendar" schedule without the title. Switch off: it is gone.
- [ ] Several bridges: Settings › Add another bridge, pair it: the first
      one is under Other bridges; home's bridge menu switches between
      them; rooms are each home's own.

## This round: the house (round 12)

- [ ] Light health check: switch a lamp off at the wall, pull to refresh:
      it is first, "Can't be reached" with the advice; switch it back on:
      all fine. A lamp with an update in the Hue app shows "Update ready".
- [ ] Automations calendar: today is chosen; the wake-up routine, an
      ok-to-wake light and a scheduled effect show on their days only;
      switching one off pauses it in the Hue app too.
- [ ] New scene › From words: "bosco al tramonto" (in Italian) gives
      greens and oranges and names the scene; "campfire" flickers;
      nonsense words say so.
- [ ] Light board on a room with an entertainment area: the lamps sit as
      placed there; dragging a finger over them paints them at once;
      Off switches one off; Paint them all paints the room.

## This round: playing and learning (round 11)

- [ ] Light farm: tap the cow: "The cow says moo" is heard as the room
      turns its colour; in each language the sound is that language's.
      Quiz: "Who says…?", a wrong animal says try again, the right one
      lights the room and a new question follows.
- [ ] Around the world: the six stories play and their fact is read
      aloud with the lights; "Hey Siri, … northern lights" works on iOS.
- [ ] My tune: record a few keys on the light piano, Keep, name it: it is
      in My tunes, plays back with the lamps; Share shows a QR code that
      another phone opens to add the tune.
- [ ] Sing and colour: allow the microphone, sing low then high: the
      lamps go from red to violet; hold a note: brighter. Leave the
      screen or lock the phone: the microphone stops.
- [ ] Weekly report: earn a routine star and start bedtime: the report
      shows the star today and tonight's bedtime; with two children each
      has their own.

## This round: fun and occasions (round 10)

- [ ] Goal!: choose Brazil, tap GOAL!: a white flash, yellow, green and
      blue popping and sweeping, then the colours for half a minute.
      Write lumifx://app/goal on an NFC sticker: tapping it celebrates for
      Brazil. A team of your own with two colours is remembered.
- [ ] Tooth fairy: plan a visit a few minutes from now in a child's room:
      the room glows softly pink and violet and goes off 15 minutes later
      (phone off). After that time the screen says she came; Read her
      message reads the letter with the child's name and adds a star.
- [ ] Occasions: each scene looks right; "Guests in 10 minutes" goes from
      dim to bright over ten minutes and stays.
- [ ] Board game referee, 3 players, 30 s: the room is red, then blue on
      Next turn, the colour reddens as the time runs out and "Time's up!"
      is said; Roll the die blinks the lamps the number said.
- [ ] Hide and seek, 10: the numbers are heard on the second as the lamps
      dim; "Ready or not, here I come!" comes with the flash; the
      searchlight sweeps the room.

## This round: everyday light (round 9)

- [ ] Light clock, "Mealtime" at a time 12 minutes away, yellow from 10:
      green, then yellow with "We eat in 10 minutes…" said, red for the
      last two minutes, a red glow at the time; the speed slider at 2x
      changes nothing.
- [ ] Light reminder on a room in 2 minutes, today, off after 5 min: the
      room breathes in its colour, stays, and switches off 5 minutes
      later; it is in the Hue app's automations as a LumiFX schedule. It
      still fires with the phone off.
- [ ] Night switch-off a few minutes from now on a lit room, fading over
      1 minute: the room dims and switches off; a room already off stays
      off.
- [ ] How do you feel? → Angry: the room goes red, the voice speaks at
      once, and over 90 s the light cools to a calm blue; Breathe
      together opens breathing. In kids mode the feelings tile is there.
- [ ] Tonight's moon: phase and percentage match a moon calendar; Show it
      on the lights lights the right side of the room for a waxing moon.
- [ ] Interval training, tabata: "Work!" is heard as the lamps turn
      green (not after), the last three seconds pulse slowly.
- [ ] Sync, REST room: a story's spark and lightning land with the word
      read aloud; piano keys light up and sound at once, from the first
      press; thunder follows the lightning closely.

## This round: storyteller voice

- [ ] iPhone with only the default Italian voice: Settings › Storyteller
      voice shows the tip to download an Enhanced/Premium voice. Download
      one in the iPhone Settings, come back: it is listed first and
      "Automatic" reads with it.
- [ ] Android with Google's engine: voices marked "Needs internet" are
      listed but Automatic picks an offline one; with Wi-Fi off a story is
      still read.
- [ ] Tap a voice: it reads "Once upon a time…" with it and is chosen; a
      story read aloud then uses it, slower than the game calls, with a
      short pause between sentences. Stop mid-story: it stops at once.
- [ ] Switch the app to another language: the voice list is that
      language's; each language keeps its own choice.

## Links and widget

- [ ] Settings › Shortcuts and automations: copy "Play Fireplace", paste it
      into Safari / Chrome: LumiFX opens and plays it. Same from a Siri
      Shortcut (iOS, "Open URL") and an Android routine or Tasker.
- [ ] The room link variant plays in that room; /stop puts the lights back.
- [ ] A link to Thunderstorm before the flashing warning was ever shown
      only opens the player.
- [ ] Android: add the LumiFX widget; it shows "Star effects…" until a
      favourite exists, then up to four tiles in the effects' colours (grey
      before Android 12); a tile plays its effect, with the app closed and
      in the background; the title opens the app.

## Accessibility and first launch

- [ ] TalkBack / VoiceOver: the home, a list, the player (lamp preview read
      as one description, sliders as percentages), the mini-player and the
      scene editor can all be used without looking.
- [ ] Reduce Motion (iOS) / Remove animations (Android): Settings shows
      "Soften flashes" always on; Thunderstorm's lightning is soft.
- [ ] Fresh install: the three welcome pages show once; "Connect now"
      pairs and finishes; reinstalling over an existing install with data
      (an update) does not show them.

## This round: independent audit

- [ ] Speed at its highest, "Soften flashes" off: Cinderella, the three
      little pigs and counting sheep never flicker; Thunderstorm still does,
      after its warning.
- [ ] Sleep timer: while the lights are fading out, choose another effect.
      The lights come back at once and the timer starts again.
- [ ] Read aloud: pause in the middle of a sentence, then resume: the
      sentence is told again from its start.
- [ ] TV Sync playing, then a story chosen: the first words are the story's
      first words.
- [ ] A story of your own with recorded lines: move a line to another
      second, save, play: the recording comes at the new second. A recording
      of 30 seconds is heard to its end.
- [ ] Unplug the bridge while a scene plays: within some ten seconds the app
      says it cannot be reached; plug it back in and the lights go on.
- [ ] Tooth fairy, bridge unplugged: cancelling says it could not, and the
      visit is still shown.
- [ ] Automations: a new ok-to-wake light saves, and that room glows at the
      times chosen.
- [ ] Kids mode on, app closed: a home-screen shortcut (long press on the
      icon) opens kids mode, not the player.
- [ ] Two phones, each with a different first child: after a sync both
      phones show both children, each with their own stars. Rename a scene
      on one and delete another: after the next sync the other phone agrees.
- [ ] Two phones with lights before appointments: each phone's lights stay
      when the other one updates its own.
- [ ] Set the speed to its highest, then start the two-minute teeth timer:
      it still takes two minutes. Stopped early, it says "Timer stopped".
- [ ] Forget the bridge while a scene plays: the lamps go back as they were.
- [ ] Family in sync: the code has ten letters and digits; typed in small
      letters with a dash it works. A wrong code says so and nothing changes
      on either phone.
- [ ] Leaving and coming home, Android: open the app, then restart the
      phone, at home after dark: the hall does not light up by itself. Come
      home with the phone's Wi-Fi off and switch it on in the house: within
      a few minutes the bridge says "home".
- [ ] Leaving and coming home, iPhone: allowed only "While using", the
      screen says "Always" is needed.
- [ ] iPhone with iOS 17 or later: the bridge is found, paired and used
      (the app now declares local networking).
- [ ] Two bridges, home set with the first: change to the second; leaving
      still switches off the first home's lights.
- [ ] Notification lights on: open the app with the bridge unplugged, close
      it, plug the bridge in: a message still flashes the lights.
- [ ] Settings › Privacy policy opens without internet, in Italian on an
      Italian phone and in English otherwise; the licences open too.
- [ ] iPhone in Italian: the questions for microphone, camera, photos,
      calendar, location and local network are in Italian.
- [ ] Android: start an effect and stop it at once, several times: the app
      never closes by itself.
- [ ] Largest font size on a small phone: routines, feelings, farm, advent
      calendar and weekly report cut nothing off.

## This round: fuller stories and ten new ones

- [ ] Play three or four stories you know with Read aloud on: each goes on
      after the part it used to stop at, reaches an ending, and the lamps do
      something with every sentence.
- [ ] Classic Tales: Cinderella (a flash with each stroke of midnight), the
      three little pigs (three houses, three lamps), Jack and the beanstalk.
- [ ] Bedtime: the lighthouse, the sleepy train and counting sheep are first
      in the list; by their last line the room is almost dark.
- [ ] Rocket to the Moon: a flash with each number, lift-off with "Lift-off!".
- [ ] The toy box, the savanna and Stromboli play to the end; "Hey Siri" finds
      the new names on iOS.

## This round: your home, backup, problems, voices, sensors

- [ ] Home › Customise the home (at the bottom, and in Settings): pin
      Bedtime and Cinema mode, drag them into the other order, hide NFC
      stickers. Back on the home: First for you with the two in that order,
      NFC stickers gone; still so after a restart.
- [ ] Search from the home: "night path" finds Around the house, "stickers"
      finds the hidden NFC stickers; both open. Reset brings all back.

- [ ] Settings › Backup, with two children, some stars, a story of your own
      with a recorded line and a dream told aloud: save one with a password
      (phone's files) and one without (a cloud drive). Phone and cloud show
      `LumiFX <date>.lumifx`.
- [ ] Delete the app, install it again: the first welcome page offers "I
      have a backup". A wrong password is refused; with the right one the
      dialog lists the children, stars and recordings; Restore: everything
      is back, the recorded line plays, the bridge asks for its button.
- [ ] Choose a photo instead of a backup: "not a LumiFX backup", nothing
      changes. On an iPad the pickers open too.

- [ ] Settings › Set it by tapping, on real lamps, with the phone's own
      speaker: the delay ends within about 50 ms of zero and "Together" is
      true. With a Bluetooth speaker: 100 to 400 ms, and the music box and
      a story read aloud are then in time. Tapping at random asks again.

- [ ] Settings › Report a problem, with the bridge unplugged for a minute
      first: the summary lists the lamps by model and the bridge problem,
      with no name of a room, lamp or child and no address. "Choose how to
      send it" opens the system's share sheet with the same text.

- [ ] Goblin Mine › Record your voice: Record, then Next line to the end.
      Play it on the lamps with Read aloud off: your voice tells it, each
      flash comes on its word even if you read slowly, and the card of the
      story shows a microphone. Skip a line and turn Read aloud on: the
      phone reads that one.

- [ ] With a Hue contact sensor: Doors and windows shows it open and
      closed within a second. Welcome light on a dark room, in the
      evening: opening the door lights it; with a lamp already on nothing
      changes. "If it stays open" 5 min, with lamps on in one room and off
      in another: only the first breathes, once; the wall panel shows it in
      red until "I know" or it closes.
- [ ] Treasure hunt with the sensor on a box: after the last room the
      phone asks to open the chest; opening it starts the golden lights.
- [ ] Control from anywhere (a build with the registration, REMOTE.md):
      Settings › Control from anywhere › Sign in opens the Hue page and comes
      back connected. With Wi-Fi off the home says "Out of home", rooms and
      scenes answer, an effect says it needs home. Leave home while an
      effect plays: it stops and the lamps go back. Wi-Fi on: the app is on
      the local network again after coming back to it. Android, "Don't keep
      activities" and no background processes in the developer options:
      signing in still ends connected.
- [ ] Backup over an older backup of the same name, on the phone and in a
      cloud drive: it opens; in flight mode, saving over one in the cloud
      fails and the older one is still good. While a restore is under way
      Back does nothing.

- [ ] Wear OS watch with both apps (same signature): the favourites show in
      the phone's language and follow a change within seconds. With LumiFX
      open on the phone, a favourite, Stop and Bedtime each say "Done" and
      the lights follow; the same with the phone locked while an effect with
      "Keep playing" is on. With LumiFX closed: "it goes on there", and the
      unlocked phone opens it. Phone switched off: "out of reach".
- [ ] Apple Watch (a build with its profile, WATCH.md): the same; with
      LumiFX closed the effect starts when it is opened within two minutes.
- [ ] iPhone widget (a build with its profile, IOS_WIDGET.md): the
      favourites show, a tap plays one, and the lock screen shows the effect
      playing with Stop.

## This round: light shows

- [ ] Home › Light shows › Hall of the Mountain King on an Entertainment
      area: the lamps change exactly with the notes, get faster with the
      music and all light up at the crashes; after the last note rings out
      the lights go back to how they were.
- [ ] The same on a room (no Entertainment area): fewer changes, but those
      that come fall on the beat.
- [ ] Listen to all sixteen on the phone's own loudspeaker: the tune is
      always clear, none much louder than the others, no crackling. Then
      on a Bluetooth speaker with "Lights and sound together" adjusted.
- [ ] Flight of the Bumblebee, Neon and William Tell, lights off in the
      room: lively but never a strobe.
- [ ] Concert: the shows follow one another with no gap to speak of; Next
      skips one; lock the phone (Android, and iPhone with "Keep playing"):
      it goes on to the next piece; after Ode to Joy it stops by itself.
- [ ] Concert with a 15 min sleep timer: after the last piece it begins
      again, and at fifteen minutes music and lights fade and stay off.
- [ ] Concert, then another room, or a lamp left out: it goes on from the
      same piece.
- [ ] Pause in the middle of a show and go on: music and lights together.
      The same switching the sounds off and on again. Pause, Next, Play:
      the next piece plays to its end.
- [ ] iPhone without a bridge: Brahms's Lullaby, lock the phone: the music
      box plays to its end (App Review tries this). Ocean stops instead.
- [ ] Put a show between two scenes in a playlist of one minute each: the
      show plays to its end.
- [ ] Sounds off: the list offers to switch them on.
- [ ] Kids mode › choose a show: it plays from its big button.
- [ ] "Play Can-can in LumiFX" with Siri, and as a favourite on the watch.

## iPad and tablets

- [ ] On an iPad (or a 10" Android tablet) in portrait: the home shows
      the four experience tiles two by two (four in a row in landscape), Stories is a grid of two
      or three columns, and the player has the setup on the left and the
      lamps, buttons and sliders on the right.
- [ ] Rotate to landscape and back: nothing overflows, the selected
      target and lights are kept.
- [ ] iPad Split View at a third of the screen: the phone layouts come
      back and remain usable.
- [ ] Largest accessibility font size: the home tiles and the effect
      grid grow with the text and nothing is cut off.

## After the full audit

- [ ] Unplug the bridge while a Hue button or a door sensor is set to do
      something, plug it in again and wait five minutes: the button and the
      door work without opening the app again.
- [ ] Edit in LumiFX an area made in the Hue app, with a gradient strip:
      the strip lies as before in the Hue app. While a Hue Sync box streams
      to an area, playing on it says that it is in use, and the box goes on.
- [ ] Kids mode: from a story that listens and from the feelings' breathing
      there is no way to the rest of the app.
- [ ] Monster hunt: spray the last one and close at once: the soft light
      comes, and goes off after the time chosen.
- [ ] Treasure hunt in three rooms, closed halfway: the lamps go back to how
      they were. With a door sensor on the way, one opening finds one room.
- [ ] Safety and limits (Settings), and the notes on doors and windows, away
      mode, night path, light reminders and notification lights: they can be
      read whole on a small phone, in your language.
- [ ] Light board: a stroke from the top to the bottom paints the lamps and
      the page stays still.
- [ ] iPhone, Settings › Storyteller voice: the path it gives to better
      voices is the one in the iPhone's own Settings, in your language.
- [ ] In German, French, Spanish and Dutch, the Settings and a game read as
      one person speaking to one reader, and each thing has one name.

## The look

- [ ] The home greets by the hour (morning, afternoon, evening, night) and
      its sky changes with it; scrolling it is smooth, also on an old phone.
- [ ] Long lists of scenes and stories scroll without stutter while their
      pictures are painted.
- [ ] The player: the lamps on the screen light the picture with the
      colours of the real ones, in time with them; playing for ten minutes
      does not warm the phone.
- [ ] Advent calendar in December: the 24 windows fit a small phone and
      a tablet, today's glows, opened ones show their little picture;
      while a surprise plays it snows and the lights along the roof take
      the colours of the lamps.
- [ ] Birthday: the candles on the cake light up together with the sparks
      on the lamps, go out when blown, and confetti falls during the party.
- [ ] How many sleeps: "Nonna's birthday" gets a cake, "Summer holidays"
      an island, "Christmas" a tree (in the language of the phone too);
      the next day comes first and larger.
- [ ] Parties and games, farm, feelings, moon, star shop, monsters, noise
      light: the pictures are clear also at the lowest brightness, and
      nothing stutters on an old phone.
- [ ] With "Reduce motion" on, no snow or confetti falls.
- [ ] Chosen chips, switches and sliders are easy to tell apart in full
      daylight and at the lowest brightness.
- [ ] Android's back gesture (swipe and hold) shows the page behind; on
      iPhone the swipe from the edge does too.
- [ ] Settings › licences lists Gabarito and Figtree.

## Store builds

- [ ] App icon and splash look right on both platforms (adaptive icon on
      Android 13+, dark and light system themes).
- [ ] Version shown in Play Console / App Store Connect matches
      `pubspec.yaml`.
- [ ] Android bundle is signed with the upload key (Play Console shows no
      "debug key" warning).
