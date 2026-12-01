# Push Notifications (FCM) — setup & testing

Blood Link sends **system push notifications** for every notification the
app already writes in-app (chat messages, blood requests, campaigns,
pledges, announcements...). No Cloud Functions, no Blaze plan — the
sender lives inside the existing `server/index.js` (Render) and FCM
itself is free on the Spark plan.

## How it works

```
Client A sends message
  → ChatService → NotificationService.notify()
      → Firestore `notifications` doc (in-app banner + list, unchanged)
      → POST {server}/push  (unawaited, fire-and-forget)
          → server reads users/{uid}.fcmTokens
          → FCM multicast → device of user B
              → app closed/background: system tray notification
              → app open: same in-app banner as today (no duplicate)
```

Rules are enforced **once, on the client**, inside
`NotificationService.notify` — category toggles (Settings →
Notifications), the master switch, block lists and the active-chat
suppression (issue 3) all apply to pushes automatically because the
`/push` call sits *after* those checks. The server does not re-check
preferences (they live in the user's local settings/doc).

## One-time setup

### 1. Firebase service account (server credential)

1. Firebase Console → **Project Settings → Service Accounts**.
2. Click **Generate new private key** → download the JSON.
3. Put the JSON's **entire contents as ONE LINE** into the Render env
   var `FIREBASE_SERVICE_ACCOUNT` (or set
   `GOOGLE_APPLICATION_CREDENTIALS` to a file path on the host).
   Never commit this file to the repo.

### 2. Shared API key (protects `/push`)

Generate a random secret, e.g.:

```
node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"
```

- Set it as `APP_API_KEY` in the Render env.
- Paste the SAME value into `lib/core/constants/assistant_config.dart`
  → `const String appApiKey = '...'` and rebuild the app.

While `APP_API_KEY` is unset on the server, `/push` answers `503` and
pushes simply don't happen (the app keeps working normally).

### 3. Deploy + install

```
cd server && npm install     # installs firebase-admin
# deploy server to Render as usual, restart
flutter build apk --debug    # or your normal release build
```

The app requests notification permission on first launch and uploads
the FCM token to `users/{uid}.fcmTokens` automatically.

## iOS note

`firebase_messaging` is wired, but iOS push needs APNs configured in
Xcode + Apple Developer account (push capability, APNs auth key
uploaded to Firebase → Project Settings → Cloud Messaging). Until
then iOS simply won't receive pushes; Android is unaffected.

## Testing

1. Sign in on two devices/accounts (or one device + a second account).
2. From account A, send a chat message to account B.
3. On B:
   - **App open** → in-app banner (same as before, no system tray dup).
   - **App backgrounded** → system notification; tap opens the chat.
   - **App killed** → system notification; tap cold-starts into the chat.
4. Same for a new blood request in your governorate (broadcast push).
5. Settings → Notifications → turn "Chat messages" off on B → no push
   AND no in-app notification (rules live in one place).
6. With B inside the conversation → no notification at all (issue 3).

Manual server check:

```
curl -X POST https://<your-render-url>/push \
  -H "Content-Type: application/json" \
  -H "X-App-Key: <APP_API_KEY>" \
  -d '{"userId":"<uid>","type":"info","title":"Test","body":"Hello","data":{"type":"info"}}'
```

Expected: `{"ok":true,"sent":1}` (or `sent:0` when the user has no
tokens — check `users/{uid}.fcmTokens` in the console).

## Round: fix-push-latency diagnosis (branch fix-push-latency)

Chain verified end-to-end by code review:
- Client `assistantBaseUrl` = deployed Vercel URL (not LAN IP). OK.
- `appApiKey` (64 chars) must equal Vercel env `APP_API_KEY`.
- Server `/push` requires `APP_API_KEY` + `FIREBASE_SERVICE_ACCOUNT`
  (or `GOOGLE_APPLICATION_CREDENTIALS`) on the Vercel project, a Firebase
  ID token, and a `data.notificationId` bound to a real
  `notifications/{id}` doc (userId=target, senderId/requestOwnerId=caller).
- Server sends `notification:{title,body}` + `data` with
  `android.priority:'high'` on channel `blood_link_default` — the SYSTEM
  TRAY displays it when the app is killed, so NO
  `FirebaseMessaging.onBackgroundMessage` handler is required. Taps route
  via `getInitialMessage`/`onMessageOpenedApp` -> `InAppNotifier.openPushData`.
- Tokens: `_saveToken` writes `users/{uid}/private/profile.fcmTokens`
  (set-merge); rules allow owner write on the private `profile` doc.
  Server reads private doc first, public `fcmTokens` as fallback.
- Device run (SM A245F): `getToken()` returned a valid 142-char token,
  but the device had NO connectivity (DNS EAI_NODATA for
  firestore.googleapis.com) so the token save could not complete and
  Firebase Auth signed out on token refresh. End-to-end push proof is
  still pending a connected device + confirmed Vercel env vars.
