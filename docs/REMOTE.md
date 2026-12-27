# Control from anywhere

Away from home, LumiFX can reach the bridge through Philips Hue's servers
(the Hue Remote API), after the user signs in with their Hue account. The
code is complete and tested against a fake of those servers; it has never
spoken to the real ones, because that needs the app's own registration.
Without it, nothing in the app mentions the feature.

## What you need to do

1. Sign in at <https://developers.meethue.com> and add a **Remote Hue API
   app** (My apps). It asks for a name, a description and a **callback
   URL**: `lumifx://app/remote`.
   If the form takes only `https://` addresses, publish a small page (the
   `site/` folder already becomes a website) that sends the browser on to
   `lumifx://app/remote` with the same `?code=…&state=…`, and give its
   address instead. Nothing changes in the app.
2. You receive a **ClientId** and a **ClientSecret**. Keep the secret out
   of the repository, of issues and of chats.
3. Add them to the GitHub repository's secrets (Settings › Secrets and
   variables › Actions) as `HUE_CLIENT_ID` and `HUE_CLIENT_SECRET`:
   `release.yml` passes them to the build. For a build by hand:

   ```
   flutter build apk --release \
     --dart-define=HUE_CLIENT_ID=… --dart-define=HUE_CLIENT_SECRET=…
   ```

4. Try it (QA_CHECKLIST.md, "Control from anywhere"), and read Philips
   Hue's terms for remote apps before publishing.

### The secret is in the app

Whoever takes the app apart can read a secret built into it. They could
then pose as LumiFX to Philips Hue; they could not reach anyone's lights
without that person signing in. To keep it out of the app, put a small
server between the two and build with `HUE_TOKEN_URL` instead of
`HUE_CLIENT_SECRET`. It receives the form LumiFX posts (`grant_type`, `code`
or `refresh_token`, `client_id`), posts it to
`https://api.meethue.com/v2/oauth2/token` with `Authorization: Basic
base64(ClientId:ClientSecret)`, and returns the answer unchanged. The
privacy policy must then mention that server.

## How it works

- `HueRemoteApi` (`lib/src/core/hue/hue_remote.dart`): the sign-in page
  (`/v2/oauth2/authorize`), codes and renewals (`/v2/oauth2/token`), the
  bridge's button pressed from afar and a key of its own
  (`PUT /route/api/0/config`, `POST /route/api`).
- `HueRemoteHttpClient` carries an ordinary `HueBridgeClient`'s requests
  under `https://api.meethue.com/route`. It adds the permission, renews it
  five minutes before it ends (once for all who wait) or when refused, and
  sends it to no other host.
- `RemoteAccess` (`lib/src/features/bridge/remote_access.dart`): the
  sign-in, step by step. The answer counts only with the random `state` the
  app sent, once and within an hour; the state is kept in the secure
  storage meanwhile, as the phone may close the app while the browser is
  open. The account's bridge must be the paired one. Permissions live in
  the phone's secure storage, one per bridge; one that could not be erased
  with its bridge goes at the next launch.
- `BridgeController.refresh` always asks at home first (three seconds when
  there is another way), then goes through `RemoteAccess`: `isAway`. An
  answer from home that comes later wins. While an effect plays
  (`patient`) the bridge has all the time it needs: it is busy, not far.
  Every
  minute at most, and when the app comes back to the screen, it looks at
  home again; a search finds the bridge at a new address meanwhile.
- Away, `PlaybackController` starts no effect and stops the one playing
  (`PlaybackNoticeKind.awayFromHome`): an effect sends many commands a
  second. Hue buttons and door events are not listened to; before a door
  is said to be still open, the bridge is asked again.

## Not confirmed

The official documentation is behind the developer login. To check with it
once registered: that a custom-scheme callback is accepted; the limits on
requests; whether the event stream is available from away (LumiFX does not
use it); how long permissions last (LumiFX goes by `expires_in`).
