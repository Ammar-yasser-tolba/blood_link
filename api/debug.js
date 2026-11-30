'use strict';
// Diagnostic: surfaces the real error when loading server/index.js on Vercel.
module.exports = (req, res) => {
  try {
    require('../server/index.js');
    res.json({ ok: true });
  } catch (e) {
    res.status(500).json({ error: String((e && e.stack) || e) });
  }
};
