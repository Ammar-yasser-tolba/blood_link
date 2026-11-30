# Blood Link Assistant — local AI server (no database)

Small Express proxy that forwards chat to the Gemini API. The API key
lives ONLY on the server — never in the app.

## 1. Install Node.js LTS

Download and install Node.js LTS (18 or newer) from https://nodejs.org —
accept the defaults. Verify in PowerShell:

```powershell
node --version
```

## 2. Install dependencies

```powershell
cd "D:\learn\Dart\DEPI Tasks\Project end\blood_link\server"
npm install
```

## 3. Get a free Gemini API key

1. Open https://aistudio.google.com/apikey in a browser.
2. Sign in with a Google account.
3. Click **Create API key** and copy it.

## 4. Run the server

PowerShell (this window only):

```powershell
$env:GEMINI_API_KEY="paste-your-key-here"
node index.js
```

You should see: `assistant server on :3000 model=gemini-2.5-flash`

Leave this window open while testing.

## 5. Test it

Browser: http://localhost:3000/health → `{"ok":true,"model":"gemini-2.5-flash"}`

POST example (PowerShell):

```powershell
curl.exe -X POST http://localhost:3000/assistant/chat `
  -H "Content-Type: application/json" `
  -d '{\"message\":\"When can I donate blood?\",\"language\":\"en\"}'
```

Expected: `{"reply":"...disclaimer...","language":"en"}`

## 6. Real phone on the same Wi-Fi

The emulator uses `10.0.2.2` automatically. A real phone needs your PC's
LAN IP — find it with:

```powershell
ipconfig
```

Look for "IPv4 Address" under your Wi-Fi adapter (e.g. `192.168.1.20`),
then set `assistantBaseUrl` in
`lib/core/constants/assistant_config.dart` to `http://192.168.1.20:3000`.

## 7. Deploy to Render (free tier)

1. Push this repo to GitHub.
2. https://render.com → sign up/log in → **New → Web Service**.
3. Connect your GitHub repo.
4. Settings:
   - **Root Directory:** `server`
   - **Build Command:** `npm install`
   - **Start Command:** `node index.js`
5. **Environment** → add `GEMINI_API_KEY` = your key.
6. Deploy. The service URL (e.g. `https://blood-link-assistant.onrender.com`)
   becomes `assistantBaseUrl` in the app config.

## API

- `GET /health` → `{ok:true, model}`
- `POST /assistant/chat` body `{message, history?, language?}` →
  `{reply, language}` or `{error}` with codes:
  `unauthorized` (401), `server_not_configured` (503), `quota` (429),
  `rate_limited` (429), `timeout` (504), `upstream`/`bad_request` (502/400).
- `POST /push` body `{userId, type, title, body, data?}` → relays an FCM
  push to `users/{userId}.fcmTokens`. Requires the `X-App-Key` header to
  match `APP_API_KEY`; disabled (503 `push_not_configured`) until both
  `APP_API_KEY` and Firebase credentials (`FIREBASE_SERVICE_ACCOUNT` or
  `GOOGLE_APPLICATION_CREDENTIALS`) are set. Full setup:
  `docs/PUSH_NOTIFICATIONS.md`.

## Optional shared-secret auth

`/assistant/chat` is open by default (fine for local dev) — anyone who
finds the URL can burn your Gemini quota, limited only by the per-IP
rate limit. For any deployed/production instance, set `ASSISTANT_API_KEY`
in the environment (or `.env`). The server then requires the
`x-assistant-key` header to match; the app sends it from
`assistantApiKey` in `lib/core/constants/assistant_config.dart` — set the
same value there before building.

```powershell
$env:ASSISTANT_API_KEY="a-long-random-string"
```

Note: the key ships inside the app binary, so this stops casual abuse
but not a determined attacker — it is obfuscation, not real security.
Keep the endpoint on HTTPS and treat the Gemini key itself as the real
secret.
