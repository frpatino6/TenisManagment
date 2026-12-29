#!/usr/bin/env node
/**
 * Herramienta auxiliar de integración para spec 009 (solo test).
 *
 * Modos:
 *   node mobile/integration_test/tools/e2e_009_db.js expire
 *     Observa la colección `matches` y, cuando aparece un partido `status:'pending'`
 *     con marcador exacto `'9-7, 7-5'`, lo simula vencido: `expiresAt` en el pasado,
 *     `date` hace 49 h (para que `hoursWaiting >= 48`) y sin `adminNotifiedAt`.
 *     Imprime `EXPIRED:<id>` y termina. Timeout ~12 minutos.
 *   node mobile/integration_test/tools/e2e_009_db.js cleanup
 *     Borra los torneos cuyo nombre empieza por `E2E 009`. Imprime `CLEANED:<n>`.
 *
 * Prohibido tocar cualquier otra colección o documento.
 */
const path = require('path');

const backendDir = path.resolve(__dirname, '../../../backend');
const mongoose = require(path.join(backendDir, 'node_modules/mongoose'));
const dotenv = require(path.join(backendDir, 'node_modules/dotenv'));

dotenv.config({ path: path.join(backendDir, '.env') });

const uri = process.env.MONGODB_URI || process.env.MONGO_URI;
if (!uri) {
  console.error('Falta MONGODB_URI/MONGO_URI en backend/.env');
  process.exit(1);
}

const mode = process.argv[2];
const SCORE = '9-7, 7-5';
const TIMEOUT_MS = 12 * 60 * 1000;
const POLL_MS = 500;
const FRESH_MS = 90 * 1000;

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function updatedDoc(res) {
  if (!res) return null;
  return res.value && typeof res.value === 'object' && '_id' in res.value
    ? res.value
    : res;
}

async function expire(connection) {
  const matches = connection.collection('matches');
  const deadline = Date.now() + TIMEOUT_MS;
  console.log(`WATCHING: matches status=pending score="${SCORE}"`);
  while (Date.now() < deadline) {
    const freshSince = new Date(Date.now() - FRESH_MS);
    const doc = await matches.findOne(
      { status: 'pending', score: SCORE, createdAt: { $gte: freshSince } },
      { sort: { createdAt: -1 } }
    );
    if (doc) {
      const now = Date.now();
      const result = await matches.findOneAndUpdate(
        { _id: doc._id, status: 'pending' },
        {
          $set: {
            expiresAt: new Date(now - 60 * 60 * 1000),
            date: new Date(now - 49 * 60 * 60 * 1000),
          },
          $unset: { adminNotifiedAt: '' },
        },
        { returnDocument: 'after' }
      );
      const updated = updatedDoc(result);
      if (updated) {
        console.log(`EXPIRED:${updated._id}`);
        return 0;
      }
    }
    await sleep(POLL_MS);
  }
  console.error('TIMEOUT: no apareció el partido pendiente de prueba');
  return 2;
}

async function cleanup(connection) {
  const tournaments = connection.collection('tournaments');
  const result = await tournaments.deleteMany({
    name: { $regex: '^E2E 009' },
  });
  console.log(`CLEANED:${result.deletedCount}`);
  return 0;
}

(async () => {
  if (mode !== 'expire' && mode !== 'cleanup') {
    console.error('Uso: node e2e_009_db.js <expire|cleanup>');
    process.exit(1);
  }
  await mongoose.connect(uri, { serverSelectionTimeoutMS: 15000 });
  let code = 1;
  try {
    code =
      mode === 'expire'
        ? await expire(mongoose.connection)
        : await cleanup(mongoose.connection);
  } catch (error) {
    console.error('ERROR:', error && error.message ? error.message : error);
    code = 1;
  } finally {
    await mongoose.disconnect();
  }
  process.exit(code);
})();
