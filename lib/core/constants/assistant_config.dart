/// Base URL of the local AI assistant proxy (`server/index.js`).
///
/// Defaults to the Android emulator loopback (`10.0.2.2` = the host PC).
/// For a REAL device on the same Wi-Fi, set this to the PC's LAN IP
/// (e.g. `http://192.168.1.20:3000` — find it with `ipconfig`).
/// For a deployed server (e.g. Render), use its `https://` URL.
///
/// WARNING: `http://` URLs are CLEARTEXT. Android blocks cleartext
/// traffic in release builds unless `usesCleartextTraffic` /
/// `networkSecurityConfig` allows it — a release APK pointed at an
/// `http://` LAN or emulator address will fail to connect. Use `https://`
/// for anything deployed.
// Non-const so tests can point the client at a local HttpServer fake.
String assistantBaseUrl = 'https://blood-link-assistant.vercel.app/api';

/// Shared secret sent as `x-assistant-key` when the server sets
/// `ASSISTANT_API_KEY`. Empty = header omitted (open dev server).
/// NOTE: embedded in the app binary this is obfuscation, not real
/// security — it only stops casual quota abuse, not a determined attacker.
const String assistantApiKey = '';

/// Shared secret sent as `X-App-Key` to `POST /push` (FCM relay on the
/// same backend). Must match the server's `APP_API_KEY` env var —
/// generate a random value, put it in BOTH places. Empty = header
/// omitted (the server rejects /push unless its own key is unset too).
const String appApiKey = 'c1de3087ae1c5a61a77b5138728a80713c1956987e419b11';
