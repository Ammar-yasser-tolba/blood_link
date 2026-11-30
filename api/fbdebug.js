'use strict';
// Diagnostic: reports FIREBASE_SERVICE_ACCOUNT presence/parseability,
// then attempts a real firebase-admin init + Firestore read.
module.exports = async (req, res) => {
  const out = {};
  const sa = process.env.FIREBASE_SERVICE_ACCOUNT || '';
  out.hasSA = sa.length > 0;
  out.saLen = sa.length;
  if (sa) {
    try {
      const j = JSON.parse(sa);
      out.project = j.project_id;
      out.hasKey = typeof j.private_key === 'string' && j.private_key.includes('BEGIN PRIVATE KEY');
    } catch (e) {
      out.parseError = String(e && e.message || e);
      return res.json(out);
    }
  }
  try {
    const admin = require('firebase-admin');
    out.adminLoaded = true;
    out.adminKeys = Object.keys(admin).slice(0, 40);
    out.adminType = typeof admin;
    out.hasCredential = typeof admin.credential;
    out.pkgVersion = (() => { try { return require('firebase-admin/package.json').version; } catch (e) { return 'n/a'; } })();
    const app = admin.initializeApp({
      credential: admin.credential.cert(JSON.parse(sa)),
    });
    out.appInit = true;
    const db = app.firestore();
    const snap = await db.collection('users').doc('cred-test-nonexistent').get();
    out.firestoreOk = true;
    out.userExists = snap.exists;
  } catch (e) {
    out.error = String((e && e.stack) || e).slice(0, 1200);
  }
  res.json(out);
};
