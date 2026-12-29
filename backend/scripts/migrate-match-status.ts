import dotenv from 'dotenv';
import path from 'path';

export function loadScriptEnv(envPath: string = path.join(__dirname, '..', '.env')): void {
  dotenv.config({ path: envPath });
}

loadScriptEnv();

const mongoose = require('mongoose') as typeof import('mongoose');
const { MatchModel } = require('../src/infrastructure/database/models/MatchModel') as typeof import('../src/infrastructure/database/models/MatchModel');

interface MigrationSummary {
  rejectedToDisputed: number;
  missingToConfirmed: number;
}

async function migrateMatchStatus(dryRun: boolean): Promise<MigrationSummary> {
  const rejectedFilter = { status: 'rejected' };
  const missingFilter = { $or: [{ status: { $exists: false } }, { status: null }] };

  if (dryRun) {
    return {
      rejectedToDisputed: await MatchModel.countDocuments(rejectedFilter),
      missingToConfirmed: await MatchModel.countDocuments(missingFilter),
    };
  }

  const rejected = await MatchModel.updateMany(rejectedFilter, { $set: { status: 'disputed' } });
  const missing = await MatchModel.updateMany(missingFilter, { $set: { status: 'confirmed' } });

  return {
    rejectedToDisputed: rejected.modifiedCount,
    missingToConfirmed: missing.modifiedCount,
  };
}

async function main(): Promise<void> {
  const dryRun = process.argv.includes('--dry-run');
  const mongoUri = process.env.MONGO_URI;
  if (!mongoUri) {
    throw new Error('MONGO_URI no está configurado');
  }
  await mongoose.connect(mongoUri, { dbName: process.env.MONGO_DB_NAME });
  try {
    const summary = await migrateMatchStatus(dryRun);
    console.log(JSON.stringify({ dryRun, ...summary }));
  } finally {
    await mongoose.disconnect();
  }
}

if (require.main === module) {
  main().catch((error) => {
    console.error('Error migrando estados de partidos:', error instanceof Error ? error.message : String(error));
    process.exit(1);
  });
}

export { migrateMatchStatus };
