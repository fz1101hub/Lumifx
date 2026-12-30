# Backlog

The thirty ideas proposed in October 2026, all to be built, a round (one
pull request) at a time. Each feature is its own commit, with tests and
its strings in the eight languages. The status is kept up to date here.

Status: `todo`, `doing`, `done` (merged on `main`, with the PR number).

## Round 9: everyday light

| # | Feature | Status |
|---|---------|--------|
| 1 | Light clock: lamps turn green, yellow, red as a set time nears ("time to leave", "dinner in 10 minutes"), for children who cannot read the time | done (#23) |
| 2 | Light reminders on the bridge: a room takes a colour at set times and days (recycling, medicine, plants), with the phone off | done (#23); taken out in round 23 |
| 3 | Night safety switch-off on the bridge: at a set time, the chosen rooms fade out and switch off | done (#23) |
| 4 | Feelings thermometer: a child taps how they feel, the room takes that colour and the voice suggests what helps | done (#23) |
| 5 | Tonight's moon: the real moon phase, worked out on the phone, shown by the lamps with a sentence before bed | done (#23) |
| 6 | Interval training: work, rest and the last seconds in light (HIIT, tabata, stretching) | done (#23) |
| 6b | Words and lights in sync: narration, read-aloud and cause-and-effect games (piano, games) answer with as little delay as possible | done (#23) |

## Round 10: fun and occasions

| # | Feature | Status |
|---|---------|--------|
| 7 | Goal! A button (also a link, widget, NFC) bursts the room into a team's colours; ready-made teams and your own | done (#24) |
| 8 | The tooth fairy's visit: a soft magic glow near dawn, a message in the morning, a special star | done (#24) |
| 9 | Moods for occasions: candlelit dinner, game night, reading, aperitivo, "guests in 10 minutes" | done (#24) |
| 10 | Board game referee: whose turn it is in their colour, a light die, a turn timer | done (#24) |
| 11 | Hide and seek: the lights dim while the seeker counts, then "Ready or not, here I come!" | done (#24) |

## Round 11: playing and learning

| # | Feature | Status |
|---|---------|--------|
| 12 | Light farm: each animal its sound and colour, and "who makes this sound?" | done (#25) |
| 13 | Around the world in light: short stories of places (aurora, cherry blossom, desert, rainforest) with a fact read aloud | done (#25) |
| 14 | My tune: compose on the light piano, save it, play it back as an effect, share it | done (#25) |
| 15 | Sing and colour: the pitch of the voice picks the colour, holding a note makes it brighter | done (#25) |
| 16 | Weekly report for parents: routines, stars and bedtimes per child | done (#25) |

## Round 12: the house

| # | Feature | Status |
|---|---------|--------|
| 17 | Light health check: unreachable lamps, weak signal, old firmware, with advice | done (#26) |
| 18 | Automations calendar: everything the bridge does by itself in one week view, switched on and off from there | done (#26) |
| 19 | Scene from a sentence: "forest at sunset" becomes colours and motion, offline, in the eight languages | done (#26) |
| 20 | Light board: paint on the room map with a finger, each lamp takes the colour passed over it | done (#26) |

## Round 13: bigger games and the family

| # | Feature | Status |
|---|---------|--------|
| 21 | Treasure hunt across rooms: riddles read aloud, the right room lights up, confirmed by a motion sensor or NFC sticker | done (#27) |
| 22 | Family quiz: questions read aloud, teams buzz in their colour, packs by age | done (#27) |
| 23 | Dream diary: the dream told in the morning, recorded, its colours shown in the room | done (#27) |
| 24 | Lights and calendar: a soft colour a few minutes before an appointment (calendar permission) | done (#27); taken out in round 23 |
| 25 | Several bridges: a second home or a large flat, chosen like a room | done (#27) |

## Round 14: the big ones

| # | Feature | Status |
|---|---------|--------|
| 26 | Light alerts for sounds: a baby crying or the doorbell make the lights flash, recognised on the phone | done (#28); taken out in round 23 |
| 27 | Remote for guests: a QR code opens a page on the home Wi-Fi to pick a colour or effect from a safe list | done (#28) |
| 28 | Family in sync through the bridge: scenes, stories, favourites and profiles the same on both parents' phones | done (#28): over the home Wi-Fi, phone to phone, as the bridge has no room for app data |
| 29 | Switch off when leaving: the last one out switches the lights off, the hall lights up on coming home in the evening | done (#28) |
| 30 | Watch: play, stop, favourites and bedtime from Wear OS and Apple Watch | done (#28): Wear OS through the playback notification, Apple Watch through the Live Activity; native watch apps in round 15 |

Notes for round 14: sound recognition runs on the phone (no audio leaves
it); the guest page is served on the local network only, behind a code
shown on the phone; geofencing needs background location and its own
privacy-policy section; the watch apps are native targets (Wear OS in
Gradle, watchOS needs an Xcode step like the iOS widget).

## Round 15: a home of your own, and out of the house

| # | Feature | Status |
|---|---------|--------|
| 31 | A home of your own: features kept first or hidden, and a search that finds features too | done (#30) |
| 32 | Full backup to a file: profiles, stars, routines, settings, stories and recordings | done (#30) |
| 33 | Guided timing of light and sound: tap when they come together, the delay sets itself | done (#30) |
| 34 | Report a problem: a technical summary without names or keys, sent only if the user wants | done (#30) |
| 35 | The family's voice in the built-in stories too, with the lights following it | done (#30) |
| 36 | Hue door and window sensors: a welcome light, a window left open, the treasure chest | done (#30); taken out in round 23, except in the treasure hunt |
| 37 | Control from outside the home (Hue remote API) | done (#30); needs the registration (REMOTE.md) |
| 38 | A real watch app (Wear OS, Apple Watch) and the iPhone widget | done (#30); the stores need a Wear OS track and two Apple profiles (WATCH.md, IOS_WIDGET.md) |

## Round 16: light shows

| # | Feature | Status |
|---|---------|--------|
| 39 | Light shows with music made on the phone: sixteen pieces, each with its own choreography, and a concert of them all | done |

## Round 17: the song that plays

| # | Feature | Status |
|---|---------|--------|
| 40 | Follow the Song: cover colours, rhythm, verses and chorus, and the words it sings turned into lights, on Android and iPhone | done; to try on real phones (QA_CHECKLIST.md); recognising by ear needs the ShazamKit service on the Apple App ID (RELEASE.md) |
| 41 | A notice, with a switch to the microphone, when an app keeps its audio from being captured | done |
| 42 | Follow the Song understands more: 80 things in eight languages, denied words stay dark, and each verse's feeling (cheerful, sad, romantic, energetic) sets colours and speed, all on the phone | done; to try on real phones (QA_CHECKLIST.md) |

## Round 18: a new look

| # | Feature | Status |
|---|---------|--------|
| 43 | A new look for the whole app, "the lit room": night blue and lamp light, two new typefaces, a picture for every effect painted with its own colours, a home whose sky follows the hour, a player where the lamps light the picture, pictures on the family pages | done; to look at on real phones (QA_CHECKLIST.md) |
| 44 | Follow the Song: a cover of one colour is only the start; more colours come as the song goes on, all of them at the first chorus | done; to try on real phones (QA_CHECKLIST.md) |
| 45 | Parties, games and children's pages as painted scenes: a house with 24 windows for Advent, a cake that lights up with the lamps, a picture for each countdown, a stadium with a ball to tap, the manor, animals, feelings, monsters, the moon over the roofs, a jar of stars, and a wall of pictures for "Parties and games" | done; to look at on real phones (QA_CHECKLIST.md) |

## Round 19: ten new ideas

| # | Feature | Status |
|---|---------|--------|
| 46 | "What shall we do now?": who is here, how much time there is and what they feel like, then three ideas among the app's games, stories and shows | done |
| 47 | The family's own surprises (words, a photo, a voice) behind the days of the Advent calendar and of the other countdowns | done |
| 48 | Sticker album: a sticker for every story, game and routine, an album for each child, golden when won three times | done |
| 49 | Play along: a rhythm game on ten of the shows' pieces, at three levels, with the lamps | done; to try on real phones (QA_CHECKLIST.md) |
| 50 | Stories that listen: three stories that wait for a breath, claps, a roar, a song or some quiet, and answer | done; to try on real phones (QA_CHECKLIST.md) |
| 51 | Stories in two languages, each sentence told in one and then the other | done; to try on real phones (QA_CHECKLIST.md) |
| 52 | The sleeps left to the next day waited for, on the phone's home screen | done; to try on real phones (QA_CHECKLIST.md); the iPhone widget needs its signing profile (IOS_WIDGET.md) |
| 53 | The family quiz with up to eight players, each buzzing from their own phone | done; to try on real phones (QA_CHECKLIST.md) |
| 54 | Stories on TV: a picture and the words of every line, in any television's browser or on a Chromecast or Google TV | done; to try on real televisions (QA_CHECKLIST.md) |
| 55 | Lamps of other makers: WiZ, LIFX and Nanoleaf, with the Hue lights or without a bridge | done; to try on real lamps (QA_CHECKLIST.md) |

## Round 20: without a bridge

| # | Feature | Status |
|---|---------|--------|
| 56 | Hue lamps with Bluetooth, played on directly by the phone with no bridge: found nearby, paired, held while they play, put back at the end | first version done, and reviewed independently; to try on one real lamp, then on more (QA_CHECKLIST.md); the store listing says "requires a Hue Bridge" until then |

## Round 21: a full audit

| # | Feature | Status |
|---|---------|--------|
| 57 | The whole app read again by five independent reviewers (native code and stores; bridge, network and sound; playing and library; games, night and house; languages, accessibility, speed and documents), every finding proved and put right | done; what needs real devices is in QA_CHECKLIST.md, "After the full audit" |

## Round 22: nothing that promises safety

| # | Feature | Status |
|---|---------|--------|
| 58 | Alarms and sensors put right for the law: smoke and CO alarms no longer recognised, what each function of the house is not for always in sight, accepted once before the light alerts listen, "Safety and limits" in Settings | done; to be read by a lawyer before the app is sold (ARCHITECTURE.md, "What LumiFX never does") |

## Round 23: nothing to count on

| # | Feature | Status |
|---|---------|--------|
| 59 | What somebody could count on is taken out, each on its own commit: light alerts for sounds, notification lights, doors and windows, lights before appointments (with the calendar permission), away mode, night path, light reminders, the cooking timer (now a free one). What earlier versions left on the bridge is listed, to be deleted | done; the rest is still to be read by a lawyer before the app is sold (ARCHITECTURE.md, "What LumiFX never does") |

## Round 24: health warnings

| # | Feature | Status |
|---|---------|--------|
| 60 | Health warnings at the opening (epilepsy, migraine, vertigo, sensitive senses, frights, what to do), again before the first fast flashes, and a note wherever the lamps flash, the room goes dark or an effort is asked | done; to be read by a doctor and a lawyer before the app is sold (ARCHITECTURE.md, "Health warnings") |
