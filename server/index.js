'use strict';

// Tiny hand-rolled .env loader: reads KEY=VALUE lines from env files in
// the server folder into process.env without overwriting real env.
// `.env` wins; `KEY.env` is a fallback for users who saved the key under
// that name. Malformed lines (no KEY= prefix, e.g. pasted PowerShell
// `$env:...` commands) are skipped by the regex.
const fs = require('fs');
const path = require('path');
for (const envFile of ['.env', 'KEY.env']) {
  try {
    for (const line of fs.readFileSync(path.join(__dirname, envFile), 'utf8').split(/\r?\n/)) {
      const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/);
      if (!m || process.env[m[1]] !== undefined) continue;
      let v = m[2].trim();
      // Unquote "..." / '...' values and strip inline comments on bare
      // values — `KEY="abc"` used to keep its quotes and break every
      // upstream call.
      const quoted =
        (v.startsWith('"') && v.endsWith('"') && v.length >= 2) ||
        (v.startsWith("'") && v.endsWith("'") && v.length >= 2);
      if (quoted) {
        v = v.slice(1, -1);
      } else {
        v = v.replace(/\s+#.*$/, '').trim();
      }
      if (v) process.env[m[1]] = v;
    }
  } catch (_) { /* env file missing/unreadable — fine */ }
}

const express = require('express');
const {
  TOPIC_LIST,
  KB_PROMPT_TEXT,
  matchTopic,
  replyFor,
} = require('./knowledge');

const PORT = Number(process.env.PORT) || 3000;
const GEMINI_API_KEY = process.env.GEMINI_API_KEY || '';
// FCM push relay (issues 12+13): firebase-admin is initialized lazily on
// the first /push call. Credentials come from FIREBASE_SERVICE_ACCOUNT
// (the service-account JSON as a single-line string) or
// GOOGLE_APPLICATION_CREDENTIALS (path to the JSON file). Never commit
// the key — see docs/PUSH_NOTIFICATIONS.md.
const FIREBASE_SERVICE_ACCOUNT = process.env.FIREBASE_SERVICE_ACCOUNT || '';
// Shared secret required on POST /push as the `X-App-Key` header. When
// unset the endpoint stays disabled (503) so the URL cannot be abused
// to spam pushes.
const APP_API_KEY = process.env.APP_API_KEY || '';
let _adminApp = null;
function adminApp() {
  if (_adminApp) return _adminApp;
  // Modular entry points: `require('firebase-admin')` resolves to the
  // app-only export under Vercel's bundler, so import subpaths directly.
  const { initializeApp, cert, applicationDefault } =
    require('firebase-admin/app');
  if (FIREBASE_SERVICE_ACCOUNT) {
    _adminApp = initializeApp({
      credential: cert(JSON.parse(FIREBASE_SERVICE_ACCOUNT)),
    });
  } else if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    _adminApp = initializeApp({ credential: applicationDefault() });
  } else {
    throw new Error('no firebase credentials configured');
  }
  return _adminApp;
}
// gemini-2.5-flash is retired for new API keys; 3.x flash models are
// current. Both overridable via env for future model rotations.
const GEMINI_MODEL = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
const GEMINI_MODEL_FALLBACK =
  process.env.GEMINI_MODEL_FALLBACK || 'gemini-3.5-flash';
const UPSTREAM_TIMEOUT_MS = 20000;
const RATE_LIMIT = 20; // requests
const RATE_WINDOW_MS = 60 * 1000;
// /push fan-out is one POST per recipient — a governorate broadcast can
// legitimately exceed the assistant-chat budget, so pushes get their
// own buckets and a higher per-uid cap. The caller↔notification-doc
// binding still gates every send.
const PUSH_RATE_LIMIT = 300;
const PUSH_IP_RATE_LIMIT = 600;
// Optional shared secret: when ASSISTANT_API_KEY is set, /assistant/chat
// requires the `x-assistant-key` header to match — the per-IP rate limit
// alone let anyone who found the URL burn the owner's Gemini quota.
// Unset = open (documented in README-server.md for local dev).
const ASSISTANT_API_KEY = process.env.ASSISTANT_API_KEY || '';
// Total serialized history budget — per-string caps alone allowed
// 12 x 4000 chars to blow past the upstream payload limit.
const HISTORY_TOTAL_MAX = 24000;

const SYSTEM_PROMPT = [
  'You are the Blood Link health assistant for Egypt (مساعد بلود لينك الصحي).',
  'Scope: blood donation, donor eligibility rules, first-aid basics, and',
  'help using the Blood Link app (requests, pledges, inbox, notifications).',
  'Style: answer in the SAME language the user writes in (Arabic or English),',
  'maximum 180 words, simple, warm, practical.',
  'HARD RULES:',
  '- Never diagnose any condition and never prescribe medication or dosage.',
  '- For ANY emergency, first instruct the user to call 123 immediately.',
  '- End EVERY reply with this exact one-line disclaimer:',
  '  "معلومات توعوية وليست بديلاً عن استشارة الطبيب".',
].join('\n');

const app = express();
// Render sits behind a proxy — trust the first hop so req.ip is the real
// client IP for the per-IP rate limit. ONLY in production (or when
// explicitly opted in); locally there is no proxy and trusting one
// would let clients spoof req.ip to bypass the rate limit.
if (process.env.NODE_ENV === 'production' || process.env.TRUST_PROXY === '1') {
  app.set('trust proxy', 1);
}
app.use(express.json({ limit: '256kb' }));

// --- Per-IP rate limit: 20 req/min -------------------------------------
const hits = new Map(); // ip -> number[]
function rateLimited(ip, limit = RATE_LIMIT) {
  const now = Date.now();
  const arr = (hits.get(ip) || []).filter((t) => now - t < RATE_WINDOW_MS);
  if (arr.length >= limit) {
    hits.set(ip, arr);
    return true;
  }
  // Also bound the map: on serverless, instances churn anyway, but a
  // long-lived process could otherwise accumulate one entry per IP
  // forever. Sweep dead entries when the map grows past a threshold.
  if (hits.size > 5000) {
    for (const [k, v] of hits) {
      if (v.every((t) => now - t >= RATE_WINDOW_MS)) hits.delete(k);
    }
  }
  arr.push(now);
  hits.set(ip, arr);
  return false;
}
// Periodic cleanup so the map cannot grow forever.
setInterval(() => {
  const now = Date.now();
  for (const [ip, arr] of hits) {
    const kept = arr.filter((t) => now - t < RATE_WINDOW_MS);
    if (kept.length) hits.set(ip, kept); else hits.delete(ip);
  }
}, RATE_WINDOW_MS).unref();

// On Vercel the app is exported as a serverless function and every
// route lives under /api; locally (node index.js) routes stay at root.
const BASE = process.env.VERCEL ? '/api' : '';

app.get(BASE + '/health', (req, res) => {
  // Don't leak the upstream model name on a public endpoint — it tells
  // an attacker exactly which quota/key to probe. Detail behind env flag.
  res.json(process.env.HEALTH_VERBOSE === '1'
    ? { ok: true, model: GEMINI_MODEL }
    : { ok: true });
});

// Public KB topic list — lets clients/tests verify the knowledge layer.
app.get(BASE + '/assistant/topics', (req, res) => {
  res.json({ topics: TOPIC_LIST });
});

// --- Personal context (layer 3) ------------------------------------------
// The app may send the SIGNED-IN user's own data so answers like "when can
// I donate again?" are computed from THIS user. Server rules: only the
// allow-listed keys below are forwarded, values are length-capped, the
// block is never logged and never stored — it lives only inside the
// single Gemini request it is attached to.
const PERSONAL_KEYS = ['bloodGroup', 'lastDonation', 'openPledges', 'language'];
const PERSONAL_MAX_LEN = 120;

function sanitizePersonal(raw) {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return null;
  const out = {};
  for (const key of PERSONAL_KEYS) {
    const v = raw[key];
    if (v == null) continue;
    const s = String(v).slice(0, PERSONAL_MAX_LEN).trim();
    if (s) out[key] = s;
  }
  return Object.keys(out).length ? out : null;
}

function personalPromptBlock(personal) {
  if (!personal) return '';
  const lines = Object.entries(personal)
    .map(([k, v]) => `  ${k}: ${v}`)
    .join('\n');
  return (
    '\n\nCURRENT USER (the person asking — their own data only):\n' +
    lines +
    '\nUse this to personalize the answer (e.g. donation timing). ' +
    'Never mention or invent other users\' data.'
  );
}

app.post(BASE + '/assistant/chat', async (req, res) => {
  if (ASSISTANT_API_KEY &&
      req.get('x-assistant-key') !== ASSISTANT_API_KEY) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  const ip = req.ip || req.socket.remoteAddress || 'unknown';
  if (rateLimited(ip)) {
    return res.status(429).json({ error: 'rate_limited' });
  }

  const body = req.body || {};
  const message = typeof body.message === 'string' ? body.message.trim() : '';
  if (!message || message.length > 4000) {
    return res.status(400).json({ error: 'bad_request' });
  }
  let history = Array.isArray(body.history) ? body.history.slice(-12) : [];
  history = history
    .filter((h) => h && (h.role === 'user' || h.role === 'assistant') &&
      typeof h.content === 'string')
    .map((h) => ({ role: h.role, content: h.content.slice(0, 4000) }));
  // Gemini rejects a conversation whose FIRST turn is not 'user' — fold
  // leading assistant turns into the first user turn instead of 502ing.
  const leading = [];
  while (history.length && history[0].role !== 'user') {
    leading.unshift(history.shift());
  }
  if (leading.length && history.length) {
    history[0].content =
      leading.map((h) => h.content).join('\n') + '\n' + history[0].content;
  }
  // Gemini rejects consecutive same-role turns — merge them so a
  // malformed client history can't turn into a 400/502.
  const merged = [];
  for (const h of history) {
    const last = merged[merged.length - 1];
    if (last && last.role === h.role) {
      last.content += '\n' + h.content;
    } else {
      merged.push({ role: h.role, content: h.content });
    }
  }
  history = merged;

  // Total-size cap: keep the NEWEST turns that fit the budget.
  let budget = HISTORY_TOTAL_MAX;
  const cappedHistory = [];
  for (let i = history.length - 1; i >= 0; i--) {
    if (history[i].content.length > budget) break;
    budget -= history[i].content.length;
    cappedHistory.unshift(history[i]);
  }
  history = cappedHistory;
  const language = body.language === 'ar' ? 'ar' : 'en';

  // Layer 1 — knowledge-base instant answers (no Gemini call, still
  // rate-limited). Works even when GEMINI_API_KEY is not configured.
  const topic = matchTopic(message);
  if (topic) {
    return res.json({
      reply: replyFor(topic, language),
      topic: topic.id,
      source: 'kb',
    });
  }

  if (!GEMINI_API_KEY) {
    return res.status(503).json({ error: 'server_not_configured' });
  }

  // Layer 2 — Gemini grounded with the FULL knowledge base + the user's
  // own personal block (sanitized above; never logged/stored).
  const systemPrompt =
    SYSTEM_PROMPT +
    '\n\nAPP KNOWLEDGE (answer using this when relevant):\n' +
    KB_PROMPT_TEXT +
    personalPromptBlock(sanitizePersonal(body.personal));

  const contents = [
    // Gemini requires 'model' (not 'assistant') for prior assistant turns.
    ...history.map((h) => ({
      role: h.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: h.content }],
    })),
    { role: 'user', parts: [{ text: message }] },
  ];

  async function callModel(model) {
    const url =
      `https://generativelanguage.googleapis.com/v1beta/models/` +
      `${model}:generateContent?key=${encodeURIComponent(GEMINI_API_KEY)}`;
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), UPSTREAM_TIMEOUT_MS);
    try {
      const r = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemPrompt }] },
          contents,
          generationConfig: {
            maxOutputTokens: 700,
            temperature: 0.4,
          },
        }),
        signal: ctrl.signal,
      });
      return r;
    } finally {
      clearTimeout(timer);
    }
  }

  try {
    let upstream = await callModel(GEMINI_MODEL);
    // One-shot fallback ONLY on a concrete model-not-found (404) — a
    // 503 capacity spike must NOT trigger a second paid call, or a
    // persistent outage doubles quota burn for zero benefit.
    if (upstream.status === 404) {
      const peek = await upstream.clone().text().catch(() => '');
      if (/model|not found|is not found/i.test(peek)) {
        upstream = await callModel(GEMINI_MODEL_FALLBACK);
      }
    }
    if (upstream.status === 429) {
      return res.status(429).json({ error: 'quota' });
    }
    if (!upstream.ok) {
      return res.status(502).json({ error: 'upstream' });
    }
    const data = await upstream.json();
    const text =
      data?.candidates?.[0]?.content?.parts
        ?.filter((p) => p && p.thought !== true)
        .map((p) => p.text || '')
        .join('')
        .trim() || '';
    if (!text) {
      return res.status(502).json({ error: 'upstream' });
    }
    return res.json({ reply: text, source: 'ai' });
  } catch (e) {
    if (e && e.name === 'AbortError') {
      return res.status(504).json({ error: 'timeout' });
    }
    return res.status(502).json({ error: 'upstream' });
  }
});

// --- FCM push relay (issues 12+13) ----------------------------------------
// The app calls this AFTER NotificationService.notify has already applied
// every in-app rule (prefs, blocks, active-chat suppression), so the
// server does NOT re-check preferences — it only relays to FCM.
// Auth: `X-App-Key` header must equal APP_API_KEY. Endpoint is disabled
// (503) until APP_API_KEY is configured.
app.post(BASE + '/push', async (req, res) => {
  if (!APP_API_KEY) {
    return res.status(503).json({ error: 'push_not_configured' });
  }
  if (req.get('X-App-Key') !== APP_API_KEY) {
    // TEMP-DIAG: reveal which auth stage failed; revert after debugging.
    return res.status(401).json({
      error: 'unauthorized', stage: 'appkey',
      gotLen: (req.get('X-App-Key') || '').length,
      wantLen: APP_API_KEY.length,
    });
  }
  // The app key ships inside the APK (extractable), so it alone cannot
  // stop abuse — cap pushes per IP AND require a Firebase ID token so
  // only a real signed-in user can trigger a push at all.
  const ip = req.ip || req.socket.remoteAddress || 'unknown';
  // Dedicated push buckets — sharing the assistant-chat IP bucket let
  // 20 chats/min silence every push from that IP (and vice versa).
  if (rateLimited('puship:' + ip, PUSH_IP_RATE_LIMIT)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  const authHeader = req.get('Authorization') || '';
  const idToken = authHeader.startsWith('Bearer ')
    ? authHeader.slice(7).trim()
    : '';
  let callerUid = '';
  try {
    const admin = adminApp();
    const { getAuth } = require('firebase-admin/auth');
    const decoded = await getAuth(admin).verifyIdToken(idToken);
    callerUid = decoded.uid || '';
  } catch (e) {
    // TEMP-DIAG: surface the verify failure; revert after debugging.
    return res.status(401).json({
      error: 'unauthorized', stage: 'token',
      detail: String((e && e.message) || e).slice(0, 300),
    });
  }
  if (!callerUid ||
      rateLimited('pushuid:' + callerUid, PUSH_RATE_LIMIT)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  const body = req.body || {};
  const userId = typeof body.userId === 'string' ? body.userId.trim() : '';
  let type = typeof body.type === 'string' ? body.type.trim() : 'info';
  let title = typeof body.title === 'string' ? body.title.trim() : '';
  let text = typeof body.body === 'string' ? body.body.slice(0, 1000) : '';
  // Type whitelist — arbitrary strings would land in client routing.
  const ALLOWED_TYPES = new Set([
    'message', 'request', 'campaign', 'fulfilled', 'request-closed',
    'expiry', 'watch', 'donate-offer', 'favourite', 'announcement',
    'info', 'rating', 'thank-you',
  ]);
  if (!ALLOWED_TYPES.has(type)) {
    return res.status(400).json({ error: 'bad_request' });
  }
  if (!userId || userId.length > 128 || !title || title.length > 200) {
    return res.status(400).json({ error: 'bad_request' });
  }
  // FCM data payloads are string:string only — coerce + cap every value.
  const rawData =
    body.data && typeof body.data === 'object' && !Array.isArray(body.data)
      ? body.data
      : {};
  const data = {};
  for (const [k, v] of Object.entries(rawData).slice(0, 20)) {
    if (typeof k !== 'string' || k.length > 64) continue;
    data[k] = String(v ?? '').slice(0, 500);
  }
  data.type = type.slice(0, 50);
  try {
    const admin = adminApp();
    const { getFirestore } = require('firebase-admin/firestore');
    const db = getFirestore(admin);
    // 'announcement' pushes are admin-only — mirror the Firestore rule
    // so a regular user cannot broadcast to everyone through the relay.
    if (type === 'announcement') {
      const callerSnap = await db.collection('users').doc(callerUid).get();
      if (callerSnap.data()?.isAdmin !== true) {
        return res.status(403).json({ error: 'forbidden' });
      }
    } else {
      // Caller↔target binding: every legitimate push is preceded by a
      // `notifications` doc the CALLER wrote (message sender or request
      // owner). Without this check any signed-in user could push
      // arbitrary text to ANY userId — phishing/spam relay. The client
      // sends the doc id as data.notificationId; verify it exists, is
      // addressed to this target, and names the caller as sender/owner.
      const notifId =
        typeof data.notificationId === 'string' ? data.notificationId : '';
      if (!notifId || notifId.length > 128) {
        return res.status(400).json({ error: 'bad_request' });
      }
      const notifSnap = await db
        .collection('notifications')
        .doc(notifId)
        .get();
      const nd = notifSnap.data() || {};
      const related =
        nd.userId === userId &&
        (nd.senderId === callerUid || nd.requestOwnerId === callerUid);
      if (!notifSnap.exists || !related) {
        return res.status(403).json({ error: 'forbidden' });
      }
      // Bind routing fields to the verified doc — a caller holding a
      // real notificationId could otherwise spoof `type` and the
      // requestId/conversationId deep-link targets in `data`.
      if (typeof nd.type === 'string' && ALLOWED_TYPES.has(nd.type)) {
        type = nd.type;
        data.type = type.slice(0, 50);
      }
      for (const key of ['requestId', 'conversationId', 'senderId']) {
        if (typeof nd[key] === 'string' && nd[key]) {
          data[key] = String(nd[key]).slice(0, 500);
        }
      }
      // senderName is display text in the push banner — rebind it to the
      // rules-validated doc too, or a caller holding a real
      // notificationId could spoof the sender name (phishing aid).
      if (typeof nd.senderName === 'string' && nd.senderName) {
        data.senderName = String(nd.senderName).slice(0, 500);
      } else {
        delete data.senderName;
      }
      // The notification doc is caller-written but RULES-validated
      // (title/body caps + type bindings), so its text is the ONLY
      // trusted copy. Requiring it non-empty closes the phishing path
      // where a caller binds a real notificationId but supplies
      // arbitrary title/body in the request body — the request values
      // are NEVER used on this branch.
      if (typeof nd.title !== 'string' || !nd.title.trim() ||
          typeof nd.body !== 'string' || !nd.body.trim()) {
        return res.status(400).json({ error: 'bad_request' });
      }
      title = nd.title.trim().slice(0, 200);
      text = nd.body.slice(0, 1000);
    }
    const userSnap = await db.collection('users').doc(userId).get();
    if (!userSnap.exists) {
      return res.json({ ok: true, sent: 0 });
    }
    // Tokens live in the owner-only private doc since the PII split;
    // fall back to the public doc for accounts not yet migrated.
    let tokensMap = userSnap.data()?.fcmTokens;
    try {
      const privSnap = await db
        .collection('users')
        .doc(userId)
        .collection('private')
        .doc('profile')
        .get();
      if (privSnap.exists && privSnap.data()?.fcmTokens) {
        tokensMap = privSnap.data().fcmTokens;
      }
    } catch (_) { /* private read failed — use public fallback */ }
    const tokens =
      tokensMap && typeof tokensMap === 'object'
        ? Object.keys(tokensMap).filter((t) => typeof t === 'string')
        : [];
    if (!tokens.length) {
      return res.json({ ok: true, sent: 0 });
    }
    const targets = tokens.slice(0, 20);
    const { getMessaging } = require('firebase-admin/messaging');
    const response = await getMessaging(admin).sendEachForMulticast({
      tokens: targets,
      notification: { title, body: text },
      data,
      android: {
        priority: 'high',
        notification: {
          channelId: 'blood_link_default',
          sound: 'default',
        },
      },
      apns: {
        payload: {
          // No `badge` field: a hardcoded value would overwrite the app
          // icon badge with a wrong count on every push.
          aps: { sound: 'default' },
        },
      },
    });
    // Prune tokens FCM reports as dead so the user doc stays clean.
    const dead = [];
    response.responses.forEach((r, i) => {
      if (r.success) return;
      const code = r.error?.code || '';
      // ONLY an explicitly dead token is pruned — `invalid-argument` can
      // also mean a malformed message payload, and pruning on it could
      // wipe every valid token after one bad send.
      if (code.includes('registration-token-not-registered')) {
        dead.push(targets[i]);
      }
    });
    if (dead.length) {
      // Prune from whichever doc actually held the tokens (private doc
      // preferred — that is where _saveToken writes them now).
      const pruneRef = tokensMap === userSnap.data()?.fcmTokens
        ? db.collection('users').doc(userId)
        : db.collection('users').doc(userId)
            .collection('private').doc('profile');
      const update = { fcmTokens: {} };
      const current =
        tokensMap && typeof tokensMap === 'object' ? tokensMap : {};
      const kept = { ...current };
      for (const t of dead) delete kept[t];
      update.fcmTokens = kept;
      await pruneRef.set(update, { merge: true });
    }
    return res.json({ ok: true, sent: response.successCount });
  } catch (e) {
    // Best-effort relay — log and never crash the request path.
    console.error('push failed:', e && e.message ? e.message : e);
    return res.status(502).json({ error: 'push_failed' });
  }
});

// --- Pledge counter (exactly-once +1) --------------------------------------
// pledgedUnits +1 used to be a client batch gated by rules — but rules
// cannot verify that the same write consumed the single-use marker, so
// a modified client could replay +1 while its pledge doc existed.
// The count now happens HERE in one transaction: countedAt is the
// exactly-once token, verified and flipped atomically with the
// increment. Client writes to pledgedUnits are denied by rules.
app.post(BASE + '/pledge-count', async (req, res) => {
  if (!APP_API_KEY) {
    return res.status(503).json({ error: 'not_configured' });
  }
  if (req.get('X-App-Key') !== APP_API_KEY) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  const ip = req.ip || req.socket.remoteAddress || 'unknown';
  if (rateLimited('pci:' + ip, 120)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  const authHeader = req.get('Authorization') || '';
  const idToken = authHeader.startsWith('Bearer ')
    ? authHeader.slice(7).trim()
    : '';
  let uid = '';
  try {
    const admin = adminApp();
    const { getAuth } = require('firebase-admin/auth');
    const decoded = await getAuth(admin).verifyIdToken(idToken);
    uid = decoded.uid || '';
  } catch (_) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  if (!uid || rateLimited('pcu:' + uid, 60)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  const body = req.body || {};
  const requestId =
    typeof body.requestId === 'string' ? body.requestId.trim() : '';
  if (!requestId || requestId.length > 200) {
    return res.status(400).json({ error: 'bad_request' });
  }
  try {
    const admin = adminApp();
    const { getFirestore, FieldValue } =
      require('firebase-admin/firestore');
    const db = getFirestore(admin);
    const pledgeRef = db
      .collection('requests')
      .doc(requestId)
      .collection('pledges')
      .doc(uid);
    const reqRef = db.collection('requests').doc(requestId);
    const markerRef = db
      .collection('pledge_counts')
      .doc(requestId + '_' + uid);
    const result = await db.runTransaction(async (tx) => {
      const [pSnap, rSnap, mSnap] = await Promise.all([
        tx.get(pledgeRef),
        tx.get(reqRef),
        tx.get(markerRef),
      ]);
      if (!pSnap.exists || !rSnap.exists) return 'missing';
      const p = pSnap.data() || {};
      // countedAt is the exactly-once token — already set means the +1
      // committed earlier; report success without re-incrementing.
      if (p.countedAt != null) return 'counted';
      if ((rSnap.data() || {}).status !== 'open') return 'closed';
      // Mirror the old 1-hour pledge-age bound: only a FRESH pledge may
      // be counted (legacy uncounted pledges are handled by the sweep,
      // which re-verifies through this same endpoint).
      const created =
        p.createdAt && typeof p.createdAt.toMillis === 'function'
          ? p.createdAt.toMillis()
          : 0;
      if (!created || Date.now() - created > 3600 * 1000) {
        return 'stale';
      }
      tx.update(pledgeRef, {
        countedAt: FieldValue.serverTimestamp(),
      });
      tx.update(reqRef, {
        pledgedUnits: FieldValue.increment(1),
      });
      // Consume any legacy single-use marker the old client flow left.
      if (mSnap.exists) tx.delete(markerRef);
      return 'ok';
    });
    return res.json({
      ok: result === 'ok' || result === 'counted',
      counted: result === 'ok',
    });
  } catch (e) {
    console.error('pledge-count failed:', e && e.message ? e.message : e);
    return res.status(500).json({ error: 'internal' });
  }
});

// --- Donor aggregates (exactly-once donation/rating counts) ---------------
// donationCount/verifiedDonor/lastDonation*, ratingSum/ratingCount/
// lastRating* and the monthly leaderboard count used to be client
// batches gated by rules checking the proof doc's aggregateCounted flag.
// Rules cannot verify that the SAME batch also flipped the flag, so a
// modified client could write the aggregates and never flip it —
// replaying the +1 forever. The whole stamp now happens HERE in one
// transaction per op: proof verified, aggregates written, flag flipped
// atomically. Client writes to those fields are denied by rules.
//
// POST { op: 'donation'|'rating', donorUid, requestId, donorName? }
app.post(BASE + '/donor-aggregate', async (req, res) => {
  if (!APP_API_KEY) {
    return res.status(503).json({ error: 'not_configured' });
  }
  if (req.get('X-App-Key') !== APP_API_KEY) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  const ip = req.ip || req.socket.remoteAddress || 'unknown';
  if (rateLimited('dai:' + ip, 120)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  const authHeader = req.get('Authorization') || '';
  const idToken = authHeader.startsWith('Bearer ')
    ? authHeader.slice(7).trim()
    : '';
  let uid = '';
  try {
    const admin = adminApp();
    const { getAuth } = require('firebase-admin/auth');
    const decoded = await getAuth(admin).verifyIdToken(idToken);
    uid = decoded.uid || '';
  } catch (_) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  if (!uid || rateLimited('dau:' + uid, 60)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  const body = req.body || {};
  const op = typeof body.op === 'string' ? body.op : '';
  const donorUid =
    typeof body.donorUid === 'string' ? body.donorUid.trim() : '';
  const requestId =
    typeof body.requestId === 'string' ? body.requestId.trim() : '';
  // Client sends its device-local month key so the leaderboard bucket
  // matches what monthlyStream queries (server UTC month would misplace
  // donations stamped near month boundaries). Validated shape only —
  // a wrong month just files the entry under a different bucket.
  const monthParam =
    typeof body.month === 'string' && /^[0-9]{6}$/.test(body.month)
      ? body.month
      : null;
  if (!donorUid || donorUid.length > 100 ||
      !requestId || requestId.length > 200 ||
      (op !== 'donation' && op !== 'rating')) {
    return res.status(400).json({ error: 'bad_request' });
  }
  try {
    const admin = adminApp();
    const { getFirestore, FieldValue } =
      require('firebase-admin/firestore');
    const db = getFirestore(admin);
    const reqRef = db.collection('requests').doc(requestId);

    // Resolve the donor doc pointer OUTSIDE the transaction (the legacy
    // random-id fallback needs a query, which transactions can't run);
    // it is re-read inside the tx so a stale pointer can't corrupt data.
    let donorRef = db.collection('donors').doc(donorUid);
    let donorProbe = await donorRef.get();
    if (!donorProbe.exists) {
      const q = await db.collection('donors')
          .where('ownerId', '==', donorUid).get();
      if (!q.empty) {
        const sorted = q.docs.slice().sort(
          (a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
        donorRef = sorted[0].ref;
        donorProbe = await donorRef.get();
      }
    }

    if (op === 'donation') {
      const donationRef = db.collection('users').doc(donorUid)
          .collection('donations').doc(requestId);
      const userRef = db.collection('users').doc(donorUid);
      const now = new Date();
      const month = monthParam ||
        (String(now.getFullYear()) +
         String(now.getMonth() + 1).padStart(2, '0'));
      const boardRef = db.collection('leaderboard')
          .doc(donorUid + '_' + month);
      const result = await db.runTransaction(async (tx) => {
        const [dSnap, rSnap, donSnap, uSnap, bSnap] = await Promise.all([
          tx.get(donationRef), tx.get(reqRef), tx.get(donorRef),
          tx.get(userRef), tx.get(boardRef),
        ]);
        if (!dSnap.exists || !rSnap.exists) return 'missing';
        const d = dSnap.data() || {};
        const r = rSnap.data() || {};
        // Same proofs the rules enforced: fulfiller recorded this
        // donation on their own fulfilled request, exactly once.
        if (d.markedByUid !== uid ||
            r.status !== 'fulfilled' || r.ownerId !== uid) {
          return 'forbidden';
        }
        if (d.aggregateCounted === true) return 'counted';
        // Mirror the rating op: no donor doc = nothing to stamp onto.
        // Report failure WITHOUT flipping the flag so a later call
        // (after the donor joins the directory) still counts — flipping
        // here would freeze a permanently partial aggregate.
        if (!donSnap.exists) return 'no_donor';
        tx.update(donationRef, { aggregateCounted: true });
        const don = donSnap.data() || {};
        const firstStamp = don.lastDonationRequestId !== requestId;
        if (firstStamp) {
          tx.set(donorRef, {
            lastDonationAt: FieldValue.serverTimestamp(),
            lastDonationRequestId: requestId,
            donationCount: FieldValue.increment(1),
            verifiedDonor: true,
          }, { merge: true });
        }
        const b = bSnap.exists ? (bSnap.data() || {}) : null;
        // The leaderboard count is written in the SAME atomic stamp as
        // the donor fields — so lastDonationRequestId === requestId
        // means it was already counted (possibly in an earlier month,
        // where the per-month board doc's requestId guard can't see
        // it). Skipping it here closes the cross-month re-stamp
        // double-count on legacy donations.
        if (firstStamp && (!b || b.requestId !== requestId)) {
          const u = uSnap.exists ? (uSnap.data() || {}) : {};
          const uname = u.name;
          const dname = don.name;
          // Display name comes ONLY from stored profile docs — a
          // caller-supplied name would let a request owner stamp
          // arbitrary text onto the donor's public leaderboard row.
          tx.set(boardRef, {
            uid: donorUid,
            name: (typeof uname === 'string' && uname ? uname :
               (typeof dname === 'string' && dname ? dname : 'Donor')),
            month: month,
            count: FieldValue.increment(1),
            showOnLeaderboard: u.leaderboardOptIn !== false,
            requestId: requestId,
            markedByUid: uid,
            updatedAt: FieldValue.serverTimestamp(),
          }, { merge: true });
        }
        return 'ok';
      });
      return res.json({ ok: result === 'ok' || result === 'counted' });
    }

    // op === 'rating'
    const ratingRef = db.collection('ratings')
        .doc(requestId + '_' + donorUid);
    const result = await db.runTransaction(async (tx) => {
      const [rateSnap, rSnap, donSnap] = await Promise.all([
        tx.get(ratingRef), tx.get(reqRef), tx.get(donorRef),
      ]);
      if (!rateSnap.exists || !rSnap.exists) return 'missing';
      const rate = rateSnap.data() || {};
      const r = rSnap.data() || {};
      if (rate.requestOwnerId !== uid ||
          r.status !== 'fulfilled' || r.ownerId !== uid) {
        return 'forbidden';
      }
      if (rate.aggregateCounted === true) return 'counted';
      // No donor doc = nothing to stamp onto — report failure WITHOUT
      // flipping the flag so a later call (after the donor joins the
      // directory) can still count the rating, matching the old
      // marker-release retry semantics.
      if (!donSnap.exists) return 'no_donor';
      const stars = typeof rate.stars === 'number' &&
          Number.isFinite(rate.stars) ? Math.trunc(rate.stars) : null;
      if (stars === null || stars < 1 || stars > 5) {
        return 'bad_data';
      }
      const don = donSnap.data() || {};
      // Re-rating the SAME request (owner deleted + re-submitted the
      // rating doc, which clears aggregateCounted): adjust ratingSum by
      // the DELTA against the stars we last counted instead of adding
      // the full value again — ratingCount only grows on a genuinely
      // new (requestId, donor) pair.
      const sameRequest = don.lastRatingRequestId === requestId;
      const prevStars = typeof don.lastRatingStars === 'number' &&
          Number.isFinite(don.lastRatingStars)
        ? Math.trunc(don.lastRatingStars)
        : null;
      // prevStars unknown on legacy docs — assume the stored stars were
      // already counted and adjust by 0 rather than double-counting.
      const deltaSum = sameRequest
        ? (prevStars !== null ? stars - prevStars : 0)
        : stars;
      const deltaCount = sameRequest ? 0 : 1;
      tx.set(donorRef, {
        ratingSum: FieldValue.increment(deltaSum),
        ratingCount: FieldValue.increment(deltaCount),
        lastRatingRequestId: requestId,
        lastRatingStars: stars,
        updatedAt: FieldValue.serverTimestamp(),
      }, { merge: true });
      tx.update(ratingRef, { aggregateCounted: true });
      return 'ok';
    });
    return res.json({
      ok: result === 'ok' || result === 'counted',
      counted: result === 'ok',
    });
  } catch (e) {
    console.error('donor-aggregate failed:', e && e.message ? e.message : e);
    return res.status(500).json({ error: 'internal' });
  }
});

// --- Account deletion -----------------------------------------------------
// POST /account/delete — the ONLY safe way to delete an account: the
// client sends its Firebase ID token, we verify it, purge every doc the
// user owns or authored (admin SDK bypasses security rules), and only
// THEN delete the Auth user. Doing auth deletion LAST means a failure
// mid-cleanup leaves the account intact instead of a zombie account
// with destroyed data (client-side ordering could never guarantee this
// because rules require auth for every write).
app.post(BASE + '/account/delete', async (req, res) => {
  const authz = req.get('Authorization') || '';
  const token = authz.startsWith('Bearer ') ? authz.slice(7).trim() : '';
  if (!token || token.length > 4096) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  let lockRef = null;
  try {
    const admin = adminApp();
    const { getAuth } = require('firebase-admin/auth');
    const { getFirestore, FieldValue } =
      require('firebase-admin/firestore');
    const auth = getAuth(admin);
    const db = getFirestore(admin);
    const decoded = await auth.verifyIdToken(token);
    const uid = decoded.uid;
    // Rate-limit + concurrency lock: two parallel calls with the same
    // still-valid token would both run the repair loops and
    // double-decrement counters. The lock doc is claimed in a
    // transaction; a fresh lock (<10min) rejects the second call, and
    // it self-expires if the instance dies mid-run. Released in
    // `finally` so a failed run can be retried immediately.
    if (rateLimited('del:' + uid, 5)) {
      return res.status(429).json({ error: 'rate_limited' });
    }
    lockRef = db.collection('account_deletion_locks').doc(uid);
    try {
      await db.runTransaction(async (tx) => {
        const s = await tx.get(lockRef);
        const started = s.data()?.startedAt?.toMillis?.() || 0;
        if (s.exists && Date.now() - started < 10 * 60 * 1000) {
          const err = new Error('delete_in_progress');
          err.code = 'delete_in_progress';
          throw err;
        }
        tx.set(lockRef, { startedAt: FieldValue.serverTimestamp() });
      });
    } catch (e) {
      if (e && e.code === 'delete_in_progress') {
        return res.status(409).json({ error: 'delete_in_progress' });
      }
      throw e;
    }

    const delQuery = async (query) => {
      const snap = await query.get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = db.batch();
        snap.docs.slice(i, i + 400).forEach((d) => batch.delete(d.ref));
        await batch.commit();
      }
    };
    const delWhere = (col, field) =>
      delQuery(db.collection(col).where(field, '==', uid));

    // Storage objects FIRST (request ids are needed before the owned
    // docs below are deleted): avatars under users/{uid}/ are
    // world-readable to signed-in users and request_reports/{id}/ holds
    // MEDICAL photos — neither is touched by Firestore/Auth cleanup.
    // Best-effort: a Storage failure must not block account deletion.
    try {
      // `admin` is the modular App — it has no .storage(); resolve the
      // Storage service explicitly (firebase-admin v14).
      const { getStorage } = require('firebase-admin/storage');
      const bucket = getStorage(admin).bucket();
      await bucket.deleteFiles({ prefix: 'users/' + uid + '/' });
      const ownedReqSnap = await db
        .collection('requests')
        .where('ownerId', '==', uid)
        .get();
      for (const d of ownedReqSnap.docs) {
        try {
          await bucket.deleteFiles({
            prefix: 'request_reports/' + d.id + '/',
          });
        } catch (_) {}
      }
    } catch (e) {
      console.error('storage cleanup failed:', e && e.message ? e.message : e);
    }

    // Owned top-level docs — recursiveDelete clears subcollections too
    // (requests/{id}/pledges, users/{uid}/donations,
    // volunteers/{id}/private). Request ids are collected first so the
    // pledge mirror docs can be swept after the requests are gone.
    const ownedRequestIds = [];
    const ownedQueries = [
      db.collection('requests').where('ownerId', '==', uid),
      db.collection('donors').where('ownerId', '==', uid),
      db.collection('volunteers').where('ownerId', '==', uid),
    ];
    for (const q of ownedQueries) {
      const snap = await q.get();
      for (const d of snap.docs) {
        if (q === ownedQueries[0]) ownedRequestIds.push(d.id);
        await db.recursiveDelete(d.ref);
      }
    }
    // Mirror docs keyed by requestId (NOT userId): every pledger's
    // pledge_index/pledge_cancels entry for the deleted requests —
    // "My pledges" would otherwise keep dead rows forever.
    for (const rid of ownedRequestIds) {
      for (const col of ['pledge_index', 'pledge_cancels', 'pledge_counts']) {
        try {
          await delQuery(db.collection(col).where('requestId', '==', rid));
        } catch (_) {}
      }
    }
    // users/{uid} last among owned docs — its donations subcollection
    // goes with it via recursiveDelete.
    await db.recursiveDelete(db.collection('users').doc(uid));

    // Bookings: each live booking contributed +1 to booking_counts —
    // repair the counters BEFORE deleting the booking docs. Each
    // decrement is batched WITH its booking delete so a mid-run death
    // can't leave an applied decrement whose source doc still exists
    // (the client fallback would then decrement a second time).
    try {
      const bookings = await db
        .collection('bookings')
        .where('userId', '==', uid)
        .get();
      for (const d of bookings.docs) {
        const data = d.data() || {};
        const bankId = data.bankId;
        const day = data.date;
        try {
          const batch = db.batch();
          if (typeof bankId === 'string' && typeof day === 'string' &&
              day) {
            const countRef = db
              .collection('booking_counts')
              .doc(bankId + '_' + day);
            const snap = await countRef.get();
            const count = Number.isInteger(snap.data()?.count)
              ? snap.data().count
              : 0;
            if (snap.exists && count > 0) {
              batch.set(
                countRef,
                {
                  count: count - 1,
                  updatedAt: FieldValue.serverTimestamp(),
                },
                { merge: true },
              );
            }
          }
          batch.delete(d.ref);
          await batch.commit();
        } catch (_) {}
      }
      await delQuery(db.collection('bookings').where('userId', '==', uid));
    } catch (e) {
      console.error('booking cleanup failed:', e);
    }

    // Owed pledgedUnits decrements: a pledge_cancels tombstone whose
    // pledge doc is already gone means a mid-cancel crash left the
    // counter +1 with the -1 still owed (client fallback does the same
    // sweep). MUST run before the pledge docs below are deleted —
    // afterwards every tombstone would look owed and double-decrement.
    try {
      const tombs = await db
        .collection('pledge_cancels')
        .where('userId', '==', uid)
        .get();
      for (const t of tombs.docs) {
        const rid = typeof t.data()?.requestId === 'string'
          ? t.data().requestId
          : '';
        if (!rid) continue;
        // counted:false tombstones mark pledges whose +1 never
        // committed — no decrement is owed; just drop the marker.
        if (t.data()?.counted === false) {
          try {
            await t.ref.delete();
          } catch (_) {}
          continue;
        }
        try {
          const pledgeSnap = await db
            .collection('requests')
            .doc(rid)
            .collection('pledges')
            .doc(uid)
            .get();
          if (pledgeSnap.exists) continue; // live pledge — handled below
          const reqSnap = await db.collection('requests').doc(rid).get();
          // Decrement and tombstone delete commit in ONE batch — a
          // mid-run death can't leave the -1 applied while the
          // tombstone survives for the client fallback to re-apply.
          const batch = db.batch();
          if (reqSnap.exists) {
            batch.set(
              reqSnap.ref,
              { pledgedUnits: FieldValue.increment(-1) },
              { merge: true },
            );
          }
          batch.delete(t.ref);
          await batch.commit();
        } catch (e) {
          console.error('owed decrement ' + t.ref.path + ':', e);
        }
      }
    } catch (e) {
      console.error('pledge_cancels sweep failed:', e);
    }

    // Authored content + personal data keyed by a userId-ish field.
    for (const [col, field] of [
      ['pledge_index', 'userId'],
      ['pledge_cancels', 'userId'],
      ['pledge_counts', 'userId'],
      ['watches', 'userId'],
      ['bookings', 'userId'],
      ['health_logs', 'userId'],
      ['notifications', 'userId'],
      ['notifications', 'requestOwnerId'],
      ['blocks', 'blockerId'],
      ['blocks', 'blockedId'],
      ['reports', 'reporterId'],
      // Aggregate markers + conversation tombstones authored by the
      // deleted user — orphaned rows carry their uid forever.
      ['rating_marks', 'ownerId'],
      ['conversation_tombstones', 'userId'],
    ]) {
      await delWhere(col, field);
    }
    // Reports FILED AGAINST the user stay for moderation, but the
    // stored display name is PII — anonymize it like ratings/thank-yous.
    {
      const r = await db
        .collection('reports')
        .where('reportedId', '==', uid)
        .get();
      for (let i = 0; i < r.docs.length; i += 400) {
        const batch = db.batch();
        r.docs.slice(i, i + 400).forEach((d) =>
          batch.update(d.ref, { reportedName: 'Deleted user' }),
        );
        await batch.commit();
      }
    }
    // Own chat messages everywhere (collectionGroup), plus pledges the
    // user made on other people's requests.
    await delQuery(
      db.collectionGroup('messages').where('senderId', '==', uid),
    );
    // Pledges on OTHER people's requests: each counted pledge (+1 with
    // countedAt) must be mirrored by a -1 on the parent request or the
    // counter stays inflated forever. Only pledges carrying countedAt
    // were actually counted — uncounted ones get no decrement.
    {
      const pledges = await db
        .collectionGroup('pledges')
        .where('uid', '==', uid)
        .get();
      const byRequest = new Map(); // requestId -> [docs]
      for (const d of pledges.docs) {
        const segs = d.ref.path.split('/');
        // requests/{requestId}/pledges/{pledgeId}
        if (segs.length < 4 || segs[0] !== 'requests' ||
            segs[2] !== 'pledges') continue;
        // Legacy pledges (pre-countedAt era) were +1'd by the old client
        // without a stamp — past the 1-hour +1 window they can never be
        // counted, so they count as counted here too (same rule as
        // pledgeEffectivelyCounted / PledgeService.cancelPledge).
        const pd = d.data() || {};
        const createdAt = pd.createdAt;
        const legacyCounted = pd.countedAt == null && createdAt &&
            typeof createdAt.toMillis === 'function' &&
            createdAt.toMillis() < Date.now() - 3600 * 1000;
        if (pd.countedAt == null && !legacyCounted) continue;
        const rid = segs[1];
        if (!byRequest.has(rid)) byRequest.set(rid, []);
        byRequest.get(rid).push(d);
      }
      // Each decrement is batched WITH the pledge deletes it pays for
      // (chunked at the 500-write batch limit): a mid-run death can't
      // leave an applied -n while source pledges still exist for the
      // client fallback to count a second time.
      for (const [rid, docs] of byRequest) {
        for (let i = 0; i < docs.length; i += 400) {
          const chunk = docs.slice(i, i + 400);
          try {
            const batch = db.batch();
            batch.set(
              db.collection('requests').doc(rid),
              {
                pledgedUnits: FieldValue.increment(-chunk.length),
              },
              { merge: true },
            );
            chunk.forEach((d) => batch.delete(d.ref));
            await batch.commit();
          } catch (e) {
            console.error(
              'pledgedUnits repair failed for ' + rid + ':', e);
          }
        }
      }
      await delQuery(
        db.collectionGroup('pledges').where('uid', '==', uid),
      );
    }
    // 1:1 conversations the user participated in: the doc embeds
    // participantIds AND participantNames (real name PII), and its
    // messages subcollection survives the senderId purge for the OTHER
    // participant's side. Deleting the whole conversation removes both —
    // the counterpart keeps their own messages in OTHER conversations.
    {
      const convs = await db
        .collection('conversations')
        .where('participantIds', 'array-contains', uid)
        .get();
      for (const d of convs.docs) await db.recursiveDelete(d.ref);
    }

    // Immutable-by-design docs: instead of deleting (ratings/thank-yous
    // belong to the request owner's history), anonymize the display
    // name exactly like the client-side account-deletion flow does.
    for (const [col, field] of [
      ['ratings', 'donorUid'],
      ['thank_yous', 'donorUid'],
    ]) {
      const snap = await db.collection(col).where(field, '==', uid).get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = db.batch();
        snap.docs.slice(i, i + 400).forEach((d) =>
          batch.update(d.ref, { donorName: 'Deleted user' }),
        );
        await batch.commit();
      }
    }
    {
      const snap = await db
        .collection('leaderboard')
        .where('uid', '==', uid)
        .get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = db.batch();
        snap.docs.slice(i, i + 400).forEach((d) =>
          batch.update(d.ref, { name: 'Deleted user' }),
        );
        await batch.commit();
      }
    }

    // Content AUTHORED by the deleted user on OTHER people's records:
    // ratings/thank-yous where they were the request owner survive the
    // request deletion (top-level docs), and their free-text
    // comment/message is their own writing — anonymize the author and
    // clear the text. donorName belongs to the rated donor and stays.
    for (const [col, field, textField] of [
      ['ratings', 'requestOwnerId', 'comment'],
      ['thank_yous', 'ownerId', 'message'],
    ]) {
      const snap = await db.collection(col).where(field, '==', uid).get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = db.batch();
        snap.docs.slice(i, i + 400).forEach((d) =>
          batch.update(d.ref, {
            [field]: 'deleted-user',
            [textField]: '',
          }),
        );
        await batch.commit();
      }
    }
    // Leaderboard rows the user VERIFIED as request owner — the uid
    // reference is dead weight; blank it like the name anonymization.
    {
      const snap = await db
        .collection('leaderboard')
        .where('markedByUid', '==', uid)
        .get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = db.batch();
        snap.docs.slice(i, i + 400).forEach((d) =>
          batch.update(d.ref, { markedByUid: 'deleted-user' }),
        );
        await batch.commit();
      }
    }
    // Notifications the user SENT to others still carry senderName
    // (real-name PII) and body text that can embed their name —
    // anonymize both; the dead senderId is harmless.
    {
      const snap = await db
        .collection('notifications')
        .where('senderId', '==', uid)
        .get();
      for (let i = 0; i < snap.docs.length; i += 400) {
        const batch = db.batch();
        snap.docs.slice(i, i + 400).forEach((d) =>
          batch.update(d.ref, {
            senderName: 'Deleted user',
            body: '',
          }),
        );
        await batch.commit();
      }
    }

    // Auth user LAST — if anything above throws, the account survives
    // intact and the client can retry.
    await auth.deleteUser(uid);
    return res.json({ ok: true });
  } catch (e) {
    const code = e && e.code ? String(e.code) : '';
    if (code.includes('id-token') || code.includes('auth/argument-error')) {
      return res.status(401).json({ error: 'unauthorized' });
    }
    console.error('account/delete failed:', e && e.message ? e.message : e);
    return res.status(500).json({ error: 'delete_failed' });
  } finally {
    if (lockRef) {
      try {
        await lockRef.delete();
      } catch (_) {}
    }
  }
});

// POST /referral — server-side referral binding. The client used to
// write referredByUid itself and then bump the inviter's invitedCount
// through Firestore rules; both fields were self-asserted, so anyone
// could credit ARBITRARY users (rules can't verify an invite code was
// really redeemed). Now the admin SDK resolves inviteCode -> inviter
// and performs the whole flow atomically-ish, bypassing rules.
// Body: { code?: string } — empty code resumes an interrupted referral.
app.post(BASE + '/referral', async (req, res) => {
  if (!APP_API_KEY) {
    return res.status(503).json({ error: 'not_configured' });
  }
  if (req.get('X-App-Key') !== APP_API_KEY) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  const authz = req.get('Authorization') || '';
  const token = authz.startsWith('Bearer ') ? authz.slice(7).trim() : '';
  if (!token || token.length > 4096) {
    return res.status(401).json({ error: 'unauthorized' });
  }
  const code = String((req.body && req.body.code) || '')
    .trim()
    .toUpperCase();
  try {
    const admin = adminApp();
    const { getAuth } = require('firebase-admin/auth');
    const { getFirestore, FieldValue } =
      require('firebase-admin/firestore');
    const auth = getAuth(admin);
    const db = getFirestore(admin);
    const decoded = await auth.verifyIdToken(token);
    const uid = decoded.uid;
    if (!uid || rateLimited('ref:' + uid)) {
      return res.status(429).json({ error: 'rate_limited' });
    }

    const meRef = db.collection('users').doc(uid);
    const meSnap = await meRef.get();
    if (!meSnap.exists) {
      return res.status(404).json({ error: 'no_user' });
    }
    const meData = meSnap.data() || {};
    // Already fully counted — idempotent success.
    if (meData.referredByUid && meData.referralCounted === true) {
      return res.json({
        ok: true,
        applied: true,
        referredByUid: meData.referredByUid,
      });
    }

    // Resolve the inviter: an existing referredByUid resumes an
    // interrupted referral; otherwise the supplied code must map to a
    // real user doc's inviteCode.
    let inviterUid = typeof meData.referredByUid === 'string'
      ? meData.referredByUid
      : '';
    if (!inviterUid) {
      if (!/^BL-[A-Z0-9]{6}$/.test(code)) {
        return res.json({ ok: true, applied: false });
      }
      // limit(1) without ordering is ambiguous when two accounts share
      // a code (6-char codes can collide): resolve ALL holders (bounded)
      // and pick the OLDEST createdAt in JS — an orderBy would silently
      // exclude legacy docs that predate the createdAt field.
      const codeOwner = (snap) => {
        if (snap.empty) return '';
        let best = snap.docs[0];
        let bestMs = Number.MAX_SAFE_INTEGER;
        for (const d of snap.docs) {
          const t = d.data()?.createdAt;
          const ms = t && typeof t.toMillis === 'function'
            ? t.toMillis()
            : Number.MAX_SAFE_INTEGER; // missing timestamp = newest
          if (ms < bestMs) {
            bestMs = ms;
            best = d;
          }
        }
        return best.id;
      };
      const inviterSnap = await db
        .collection('users')
        .where('inviteCode', '==', code)
        .limit(10)
        .get();
      inviterUid = codeOwner(inviterSnap);
      if (!inviterUid) {
        return res.json({ ok: true, applied: false });
      }
      if (inviterUid === uid) {
        return res.json({ ok: true, applied: false });
      }
      // referredByUid is NO LONGER written here — the bind and the
      // inviter credit commit in ONE transaction below. The old
      // non-transactional set let two concurrent calls with different
      // codes both bind (last write wins) and credit BOTH inviters.
    } else if (code && /^BL-[A-Z0-9]{6}$/.test(code)) {
      // A DIFFERENT valid code must not steal an existing referral —
      // but a matching/empty code is fine (resume path).
      const inviterSnap = await db
        .collection('users')
        .where('inviteCode', '==', code)
        .limit(10)
        .get();
      const otherOwner = codeOwner(inviterSnap);
      if (otherOwner && otherOwner !== inviterUid) {
        return res.json({ ok: true, applied: false });
      }
    }

    // Bind + credit in ONE transaction spanning BOTH docs: re-read the
    // referred user's doc inside the tx so a concurrent call with a
    // different code sees referredByUid already set and backs out —
    // the loser's inviter is never credited. The inviter-side proof
    // (referralProofs[uid]) makes the +1 exactly-once per pair.
    const inviterRef = db.collection('users').doc(inviterUid);
    let applied = false;
    let boundInviter = inviterUid;
    await db.runTransaction(async (tx) => {
      const meT = await tx.get(meRef);
      const meTData = meT.data() || {};
      if (meTData.referralCounted === true && meTData.referredByUid) {
        applied = true;
        boundInviter = meTData.referredByUid;
        return; // already fully applied — idempotent
      }
      const bound = typeof meTData.referredByUid === 'string'
        ? meTData.referredByUid
        : '';
      if (bound && bound !== inviterUid) {
        return; // lost the race — first referrer wins, no credit
      }
      const invT = await tx.get(inviterRef);
      if (!invT.exists) return;
      const invData = invT.data() || {};
      const proofs =
        invData.referralProofs && typeof invData.referralProofs === 'object'
          ? invData.referralProofs
          : {};
      const alreadyCounted = proofs[uid] === true;
      tx.set(meRef, {
        referredByUid: inviterUid,
        referralCounted: true,
        updatedAt: FieldValue.serverTimestamp(),
      }, { merge: true });
      if (!alreadyCounted) {
        tx.set(
          inviterRef,
          {
            invitedCount: FieldValue.increment(1),
            ['referralProofs.' + uid]: true,
            updatedAt: FieldValue.serverTimestamp(),
          },
          { merge: true },
        );
      }
      applied = true;
      boundInviter = inviterUid;
    });
    if (!applied) {
      return res.json({ ok: true, applied: false });
    }
    return res.json({ ok: true, applied: true, referredByUid: boundInviter });
  } catch (e) {
    const code = e && e.code ? String(e.code) : '';
    if (code.includes('id-token') || code.includes('auth/argument-error')) {
      return res.status(401).json({ error: 'unauthorized' });
    }
    console.error('referral failed:', e && e.message ? e.message : e);
    return res.status(500).json({ error: 'referral_failed' });
  }
});

// Exported for Vercel serverless (api/index.js requires this file);
// locally we still bind a port when run directly with `node index.js`.
module.exports = app;
if (!process.env.VERCEL) {
  app.listen(PORT, () => {
    console.log(`assistant server on :${PORT} model=${GEMINI_MODEL}`);
  });
}
