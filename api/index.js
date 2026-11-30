'use strict';

// Vercel serverless entry: exposes the Express app from server/index.js.
// On Vercel, process.env.VERCEL is set so the app skips app.listen and
// mounts its routes under /api (see server/index.js BASE).
module.exports = require('../server/index.js');
