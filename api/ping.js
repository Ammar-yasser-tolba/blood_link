'use strict';
// Diagnostic endpoint — verifies Vercel functions work at all.
module.exports = (req, res) => {
  res.json({ ok: true, ts: Date.now() });
};
