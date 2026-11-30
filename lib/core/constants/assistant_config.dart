/// Base URL of the local AI assistant proxy (`server/index.js`).
///
/// Defaults to the Android emulator loopback (`10.0.2.2` = the host PC).
/// For a REAL device on the same Wi-Fi, set this to the PC's LAN IP
/// (e.g. `http://192.168.1.20:3000` — find it with `ipconfig`).
/// For a deployed server (e.g. Render), use its `https://` URL.
const String assistantBaseUrl = 'http://10.0.2.2:3000';
