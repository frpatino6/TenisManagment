import dotenv from 'dotenv';
import path from 'path';

export function loadScriptEnv(envPath: string = path.join(__dirname, '..', '.env')): void {
  dotenv.config({ path: envPath });
}

loadScriptEnv();

const mongoose = require('mongoose') as typeof import('mongoose');
const { TenantModel } = require('../src/infrastructure/database/models/TenantModel') as typeof import('../src/infrastructure/database/models/TenantModel');
const { SecretCipher } = require('../src/infrastructure/services/SecretCipher') as typeof import('../src/infrastructure/services/SecretCipher');

interface MigrationSummary {
  scanned: number;
  migrated: number;
  alreadyEncrypted: number;
  withoutSecrets: number;
}

async function migratePaymentSecrets(dryRun: boolean): Promise<MigrationSummary> {
  const cipher = new SecretCipher();
  cipher.assertKeyConfigured();
  const summary: MigrationSummary = {
    scanned: 0,
    migrated: 0,
    alreadyEncrypted: 0,
    withoutSecrets: 0,
  };

  const tenants = await TenantModel.find({ 'config.payments.wompi': { $exists: true } });

  for (const tenant of tenants) {
    summary.scanned += 1;
    const wompi = tenant.config?.payments?.wompi;
    if (!wompi) {
      summary.withoutSecrets += 1;
      continue;
    }

    const integrityKey = wompi.integrityKey;
    const eventsKey = wompi.eventsKey;
    const integrityNeedsMigration = Boolean(integrityKey) && !cipher.isEncrypted(integrityKey);
    const eventsNeedsMigration = Boolean(eventsKey) && !cipher.isEncrypted(eventsKey);

    if (!integrityNeedsMigration && !eventsNeedsMigration) {
      if (integrityKey || eventsKey) summary.alreadyEncrypted += 1;
      else summary.withoutSecrets += 1;
      continue;
    }

    if (!dryRun) {
      const updated: Record<string, string> = {};
      if (integrityNeedsMigration && integrityKey) {
        updated.integrityKey = cipher.encrypt(integrityKey);
      }
      if (eventsNeedsMigration && eventsKey) {
        updated.eventsKey = cipher.encrypt(eventsKey);
      }
      await TenantModel.updateOne(
        { _id: tenant._id },
        { $set: { 'config.payments.wompi': { ...wompi, ...updated } } },
      );
    }
    summary.migrated += 1;
  }

  return summary;
}

async function main(): Promise<void> {
  const dryRun = process.argv.includes('--dry-run');
  const mongoUri = process.env.MONGO_URI;
  if (!mongoUri) {
    throw new Error('MONGO_URI no está configurado');
  }
  await mongoose.connect(mongoUri, { dbName: process.env.MONGO_DB_NAME });
  try {
    const summary = await migratePaymentSecrets(dryRun);
    console.log(JSON.stringify({ dryRun, ...summary }));
  } finally {
    await mongoose.disconnect();
  }
}

if (require.main === module) {
  main().catch((error) => {
    console.error('Error migrando secretos de pago:', error instanceof Error ? error.message : String(error));
    process.exit(1);
  });
}

export { migratePaymentSecrets };
