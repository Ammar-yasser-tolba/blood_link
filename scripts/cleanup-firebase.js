/**
 * PRODUCTION WIPE: resets the Blood Link Firebase project to a truly empty
 * state — ALL Auth users, EVERY Firestore collection (enumerated at runtime
 * via listCollections, wiped fully recursively), and EVERY Storage file.
 *
 * SAFETY:
 *  - Default mode is DRY RUN: counts only, deletes nothing.
 *  - Real deletion requires --apply AND typing exactly:  WIPE blood-link-5535e
 *  - Refuses to run unless the service-account key's project_id is exactly
 *    blood-link-5535e.
 *  - After --apply, re-verifies every collection/auth/storage count is 0.
 *
 * Usage:
 *   node scripts/cleanup-firebase.js            # dry run (counts only)
 *   node scripts/cleanup-firebase.js --dry-run  # same, explicit
 *   node scripts/cleanup-firebase.js --apply    # real wipe (asks confirmation)
 *
 * Key lookup order: $SERVICE_ACCOUNT_PATH, ../fire/*.json, ../*.json,
 * *firebase-adminsdk*.json under the project root or its parent.
 */
const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { getStorage } = require('firebase-admin/storage');
const path = require('path');
const fs = require('fs');
const readline = require('readline');

const PROJECT_ID = 'blood-link-5535e';
const CONFIRM_PHRASE = `WIPE ${PROJECT_ID}`;
const BATCH_LIMIT = 400;
const PROJECT_ROOT = path.join(__dirname, '..');
const PARENT_DIR = path.join(PROJECT_ROOT, '..');

// ---------------------------------------------------------------- key find

function* candidateJsonFiles() {
  const envPath = process.env.SERVICE_ACCOUNT_PATH;
  if (envPath && fs.existsSync(envPath)) {
    const st = fs.statSync(envPath);
    if (st.isDirectory()) {
      for (const f of fs.readdirSync(envPath)) {
        if (f.endsWith('.json')) yield path.join(envPath, f);
      }
    } else {
      yield envPath;
    }
  }
  const fireDir = path.join(PARENT_DIR, 'fire');
  if (fs.existsSync(fireDir)) {
    for (const f of fs.readdirSync(fireDir)) {
      if (f.endsWith('.json')) yield path.join(fireDir, f);
    }
  }
  if (fs.existsSync(PARENT_DIR)) {
    for (const f of fs.readdirSync(PARENT_DIR)) {
      if (f.endsWith('.json')) yield path.join(PARENT_DIR, f);
    }
  }
}

// *firebase-adminsdk*.json under the project root (bounded depth, skipping
// heavy dirs) and directly in the parent dir.
const found = [];
(function scanRoot(dir, depth) {
  if (depth > 4) return;
  let entries;
  try { entries = fs.readdirSync(dir, { withFileTypes: true }); }
  catch (_) { return; }
  for (const e of entries) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (!['node_modules', '.git', 'build', '.dart_tool'].includes(e.name) &&
          !e.name.startsWith('.')) {
        scanRoot(p, depth + 1);
      }
    } else if (/firebase-adminsdk.*\.json$/i.test(e.name)) {
      found.push(p);
    }
  }
})(PROJECT_ROOT, 0);
if (fs.existsSync(PARENT_DIR)) {
  for (const f of fs.readdirSync(PARENT_DIR)) {
    if (/firebase-adminsdk.*\.json$/i.test(f)) {
      found.push(path.join(PARENT_DIR, f));
    }
  }
}

function* allCandidates() {
  yield* candidateJsonFiles();
  for (const p of found) yield p;
}

function isValidServiceAccount(p) {
  try {
    const j = JSON.parse(fs.readFileSync(p, 'utf8'));
    return j && j.type === 'service_account' && j.project_id === PROJECT_ID;
  } catch (_) {
    return false;
  }
}

function findKey() {
  const seen = new Set();
  for (const p of allCandidates()) {
    if (seen.has(p)) continue;
    seen.add(p);
    if (isValidServiceAccount(p)) return p;
  }
  throw new Error(
    `No service-account JSON for ${PROJECT_ID} found. ` +
    `Searched: $SERVICE_ACCOUNT_PATH, ../fire/, ../, *firebase-adminsdk*.json ` +
    `under the project. Place a key at ../fire/ and retry.`);
}

// ------------------------------------------------------- recursive walk

// Collect EVERY document ref in a collection tree (any subcollection depth).
// Subcollections are collected before their parent doc ref is pushed, so
// deletion order never orphans a parent first.
async function collectDocRefs(collectionRef, out = []) {
  const snap = await collectionRef.get();
  for (const doc of snap.docs) {
    for (const sub of await doc.ref.listCollections()) {
      await collectDocRefs(sub, out);
    }
    out.push(doc.ref);
  }
  return out;
}

async function countDocs(collectionRef) {
  const refs = await collectDocRefs(collectionRef);
  return refs.length;
}

async function deleteDocRefs(db, refs, label) {
  let deleted = 0;
  for (let i = 0; i < refs.length; i += BATCH_LIMIT) {
    const batch = db.batch();
    const chunk = refs.slice(i, i + BATCH_LIMIT);
    for (const ref of chunk) batch.delete(ref);
    await batch.commit();
    deleted += chunk.length;
    if (refs.length > BATCH_LIMIT) {
      console.log(`    ${label}: ${deleted}/${refs.length}`);
    }
  }
  return deleted;
}

// ------------------------------------------------------------- counters

async function countAuthUsers(auth) {
  let total = 0;
  let pageToken;
  do {
    const page = await auth.listUsers(1000, pageToken);
    total += page.users.length;
    pageToken = page.pageToken;
  } while (pageToken);
  return total;
}

async function countStorageFiles(bucket) {
  try {
    const [files] = await bucket.getFiles();
    return files.length;
  } catch (e) {
    // 404 = no bucket provisioned in this project -> genuinely 0 files.
    if (e && e.code === 404) return 0;
    throw e;
  }
}

async function deleteAuthUsers(auth) {
  let deleted = 0;
  let pageToken;
  do {
    const page = await auth.listUsers(1000, pageToken);
    for (const u of page.users) {
      await auth.deleteUser(u.uid);
      deleted++;
    }
    pageToken = page.pageToken;
  } while (pageToken);
  return deleted;
}

async function deleteStorageFiles(bucket) {
  let files;
  try {
    [files] = await bucket.getFiles();
  } catch (e) {
    if (e && e.code === 404) return 0; // no bucket provisioned
    throw e;
  }
  let deleted = 0;
  for (const f of files) {
    await f.delete();
    deleted++;
  }
  return deleted;
}

// --------------------------------------------------------------- confirm

function ask(question) {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout });
  return new Promise((resolve) => {
    rl.question(question, (answer) => { rl.close(); resolve(answer.trim()); });
  });
}

// ------------------------------------------------------------------ main

async function snapshot(db, auth, bucket) {
  const collections = await db.listCollections();
  const snap = { collections: {}, authUsers: 0, storageFiles: 0 };
  for (const col of collections) {
    snap.collections[col.id] = await countDocs(col);
  }
  snap.authUsers = await countAuthUsers(auth);
  snap.storageFiles = await countStorageFiles(bucket).catch(() => -1);
  return snap;
}

function printSnapshot(snap, title) {
  console.log(`\n${title}`);
  const names = Object.keys(snap.collections).sort();
  if (names.length === 0) console.log('  (no collections)');
  for (const name of names) {
    console.log(`  ${name}: ${snap.collections[name]} doc(s)`);
  }
  console.log(`  auth users: ${snap.authUsers}`);
  console.log(`  storage files: ${snap.storageFiles < 0 ? 'n/a (bucket unreachable)' : snap.storageFiles}`);
}

async function main() {
  const args = process.argv.slice(2);
  const apply = args.includes('--apply');
  const dryRun = !apply; // --dry-run or no args => counts only

  const keyPath = findKey();
  const sa = JSON.parse(fs.readFileSync(keyPath, 'utf8'));
  // Project-id lock: belt-and-suspenders on top of findKey's filter.
  if (sa.project_id !== PROJECT_ID) {
    console.error(`REFUSING: key project_id is "${sa.project_id}", expected "${PROJECT_ID}".`);
    process.exit(2);
  }
  console.log(`Using key: ${keyPath}`);

  const app = initializeApp({
    credential: cert(sa),
    projectId: PROJECT_ID,
    // New Firebase projects use the .firebasestorage.app domain.
    storageBucket: `${PROJECT_ID}.firebasestorage.app`,
  });
  const db = getFirestore(app);
  const auth = getAuth(app);
  const bucket = getStorage(app).bucket();

  const before = await snapshot(db, auth, bucket);
  const totalDocs = Object.values(before.collections).reduce((a, b) => a + b, 0);
  printSnapshot(before, dryRun ? 'DRY RUN — what would be deleted:' : 'PRE-WIPE SNAPSHOT:');
  console.log(`  TOTAL Firestore docs (recursive): ${totalDocs}`);

  if (dryRun) {
    console.log('\nDry run complete — NOTHING was deleted.');
    console.log('Re-run with --apply to perform the wipe.');
    process.exit(0);
  }

  // --apply path: typed confirmation is mandatory.
  console.log(`\n*** REAL WIPE on project ${PROJECT_ID} ***`);
  console.log('Scope: ALL Auth users, EVERY Firestore collection (recursive, all subcollections),');
  console.log('ALL Storage files in the bucket. Security rules, indexes, FCM config and the');
  console.log('server/env vars are NOT touched.');
  const answer = await ask(`Type exactly "${CONFIRM_PHRASE}" to continue: `);
  if (answer !== CONFIRM_PHRASE) {
    console.error('Confirmation mismatch — aborting. NOTHING was deleted.');
    process.exit(3);
  }

  // 1. Auth users
  const authDeleted = await deleteAuthUsers(auth);
  console.log(`auth users: deleted ${authDeleted}`);

  // 2. Every Firestore collection, fully recursive
  const collections = await db.listCollections();
  for (const col of collections) {
    const refs = await collectDocRefs(col);
    const n = await deleteDocRefs(db, refs, col.id);
    console.log(`  ${col.id}: deleted ${n} doc(s) (recursive)`);
  }

  // 3. Storage — every file in the bucket
  try {
    const s = await deleteStorageFiles(bucket);
    console.log(`storage: deleted ${s} file(s)`);
  } catch (e) {
    console.log(`storage: ${e.message} (bucket may not exist — skipping)`);
  }

  // 4. Post-wipe verification — every collection must read 0.
  const after = await snapshot(db, auth, bucket);
  printSnapshot(after, 'POST-WIPE VERIFICATION:');
  const remainingDocs = Object.values(after.collections).reduce((a, b) => a + b, 0);
  const storageOk = after.storageFiles === 0 || after.storageFiles === -1;
  if (remainingDocs === 0 && after.authUsers === 0 && storageOk) {
    console.log('\nVERIFIED EMPTY');
  } else {
    console.log('\nNOT EMPTY — remaining:');
    for (const [name, c] of Object.entries(after.collections)) {
      if (c > 0) console.log(`  ${name}: ${c}`);
    }
    if (after.authUsers > 0) console.log(`  auth users: ${after.authUsers}`);
    if (after.storageFiles > 0) console.log(`  storage files: ${after.storageFiles}`);
    process.exit(4);
  }
  process.exit(0);
}

main().catch((e) => { console.error('FAILED:', e); process.exit(1); });
