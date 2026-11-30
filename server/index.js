'use strict';

// Tiny hand-rolled .env loader (<=10 lines): reads KEY=VALUE lines from
// .env in the server folder into process.env without overwriting real env.
const fs = require('fs');
const path = require('path');
try {
  for (const line of fs.readFileSync(path.join(__dirname, '.env'), 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/);
    if (m && process.env[m[1]] === undefined) process.env[m[1]] = m[2];
  }
} catch (_) { /* no .env file — fine */ }

const express = require('express');

const PORT = Number(process.env.PORT) || 3000;
const GEMINI_API_KEY = process.env.GEMINI_API_KEY || '';
// Current free-tier flash model; previous flash kept as one-shot fallback.
const GEMINI_MODEL = 'gemini-2.5-flash';
const GEMINI_MODEL_FALLBACK = 'gemini-2.0-flash';
const UPSTREAM_TIMEOUT_MS = 20000;
const RATE_LIMIT = 20; // requests
const RATE_WINDOW_MS = 60 * 1000;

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
// client IP for the per-IP rate limit.
app.set('trust proxy', 1);
app.use(express.json({ limit: '256kb' }));

// --- Per-IP rate limit: 20 req/min -------------------------------------
const hits = new Map(); // ip -> number[]
function rateLimited(ip) {
  const now = Date.now();
  const arr = (hits.get(ip) || []).filter((t) => now - t < RATE_WINDOW_MS);
  if (arr.length >= RATE_LIMIT) {
    hits.set(ip, arr);
    return true;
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

app.get('/health', (req, res) => {
  res.json({ ok: true, model: GEMINI_MODEL });
});

app.post('/assistant/chat', async (req, res) => {
  const ip = req.ip || req.socket.remoteAddress || 'unknown';
  if (rateLimited(ip)) {
    return res.status(429).json({ error: 'rate_limited' });
  }
  if (!GEMINI_API_KEY) {
    return res.status(503).json({ error: 'server_not_configured' });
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
  const language = body.language === 'ar' ? 'ar' : 'en';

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
          systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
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
    // One-shot fallback to the previous flash model on a model-name error.
    if (upstream.status === 404 || upstream.status === 400) {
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
        ?.map((p) => p.text || '')
        .join('')
        .trim() || '';
    if (!text) {
      return res.status(502).json({ error: 'upstream' });
    }
    return res.json({ reply: text, language });
  } catch (e) {
    if (e && e.name === 'AbortError') {
      return res.status(504).json({ error: 'timeout' });
    }
    return res.status(502).json({ error: 'upstream' });
  }
});

app.listen(PORT, () => {
  console.log(`assistant server on :${PORT} model=${GEMINI_MODEL}`);
});
