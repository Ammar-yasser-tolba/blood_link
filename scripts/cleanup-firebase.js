/**
 * ONE-OFF cleanup: wipes ALL user data from the Blood Link Firebase project.
 * Deletes every Auth user, all docs in users/requests/donors/conversations
 * (+messages subcollections)/notifications/volunteers/settings, all files
 * under Storage users/, including the seed markers.
 *
 * Usage: node scripts/cleanup-firebase.js
 * Requires: firebase-admin (installed in scripts/) and the service-account
 * JSON at ../fire/ (path overridable via SERVICE_ACCOUNT_PATH).
 */
const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { getStorage } = require('firebase-admin/storage');
const path = require('path');
const fs = require('fs');

const PROJECT_ID = 'blood-link-5535e';
const KEY_CANDIDATES = [
  process.env.SERVICE_ACCOUNT_PATH,
  path.join(__dirname, '..', '..', 'fire'),
].filter(Boolean);

function findKey() {
  for (const dir of KEY_CANDIDATES) {
    if (!fs.existsSync(dir)) continue;
    const stat = fs.statSync(dir);
    const files = stat.isDirectory()
      ? fs.readdirSync(dir).filter((f) => f.endsWith('.json'))
      : [path.basename(dir)];
    for (const f of files) {
      const p = stat.isDirectory() ? path.join(dir, f) : dir;
      try {
        const j = JSON.parse(fs.readFileSync(p, 'utf8'));
        if (j.type === 'service_account' && j.project_id === PROJECT_ID) {
          return p;
        }
      } catch (_) { /* not JSON / not ours */ }
    }
  }
  throw new Error(`No service-account JSON for ${PROJECT_ID} found`);
}

async function deleteCollection(db, col) {
  // Recursive delete: handles subcollections (conversations/messages).
  const snap = await db.collection(col).get();
  let n = 0;
  for (const doc of snap.docs) {
    for (const c of await doc.ref.listCollections()) {
      const subSnap = await c.get();
      for (const sd of subSnap.docs) await sd.ref.delete();
    }
    await doc.ref.delete();
    n++;
  }
  console.log(`  ${col}: deleted ${n} doc(s)`);
  return n;
}

async function main() {
  const keyPath = findKey();
  console.log(`Using key: ${keyPath}`);
  const sa = JSON.parse(fs.readFileSync(keyPath, 'utf8'));
  const app = initializeApp({
    credential: cert(sa),
    projectId: PROJECT_ID,
    storageBucket: `${PROJECT_ID}.appspot.com`,
  });
  const db = getFirestore(app);
  const bucket = getStorage(app).bucket();

  // 1. Auth users
  let authCount = 0;
  let pageToken;
  do {
    const page = await getAuth(app).listUsers(1000, pageToken);
    for (const u of page.users) {
      await getAuth(app).deleteUser(u.uid);
      authCount++;
    }
    pageToken = page.pageToken;
  } while (pageToken);
  console.log(`auth users: deleted ${authCount}`);

  // 2. Firestore collections (incl. settings seed markers)
  for (const col of ['users', 'requests', 'donors', 'conversations',
                     'notifications', 'volunteers', 'settings']) {
    await deleteCollection(db, col);
  }

  // 3. Storage under users/
  try {
    const [files] = await bucket.getFiles({ prefix: 'users/' });
    let s = 0;
    for (const f of files) { await f.delete(); s++; }
    console.log(`storage users/: deleted ${s} file(s)`);
  } catch (e) {
    console.log(`storage users/: ${e.message} (bucket may not exist — skipping)`);
  }

  // 4. Verify emptiness
  console.log('\nVerification:');
  for (const col of ['users', 'requests', 'donors', 'conversations',
                     'notifications', 'volunteers', 'settings']) {
    const agg = await db.collection(col).count().get();
    console.log(`  ${col}: ${agg.data().count} doc(s) remaining`);
  }
  const remaining = await getAuth(app).listUsers(1000);
  console.log(`  auth users remaining: ${remaining.users.length}`);
  console.log('DONE');
  process.exit(0);
}

main().catch((e) => { console.error('FAILED:', e); process.exit(1); });
