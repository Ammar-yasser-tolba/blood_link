'use strict';
// Diagnostic: reports FIREBASE_SERVICE_ACCOUNT presence/parseability.
module.exports = (req, res) => {
  const sa = process.env.FIREBASE_SERVICE_ACCOUNT || '';
  const out = {
    hasSA: sa.length > 0,
    saLen: sa.length,
    saStart: sa.slice(0, 40),
    saEnd: sa.slice(-40),
  };
  if (sa) {
    try {
      const j = JSON.parse(sa);
      out.parsed = true;
      out.project = j.project_id;
      out.hasKey = typeof j.private_key === 'string' && j.private_key.includes('BEGIN PRIVATE KEY');
    } catch (e) {
      out.parsed = false;
      out.parseError = String(e && e.message || e);
    }
  }
  res.json(out);
};
