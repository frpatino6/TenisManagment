import dotenv from 'dotenv';
import path from 'path';

export function loadScriptEnv(envPath: string = path.join(__dirname, '..', '.env')): void {
  dotenv.config({ path: envPath });
}

loadScriptEnv();

const mongoose = require('mongoose') as typeof import('mongoose');
const { TenantModel } = require('../src/infrastructure/database/models/TenantModel') as typeof import('../src/infrastructure/database/models/TenantModel');

interface MigrationSummary {
  totalTenants: number;
  migrated: number;
  alreadyMigrated: number;
}

async function migrateOnboarding(dryRun: boolean): Promise<MigrationSummary> {
  const summary: MigrationSummary = {
    totalTenants: 0,
    migrated: 0,
    alreadyMigrated: 0,
  };

  const tenants = await TenantModel.find({});
  summary.totalTenants = tenants.length;

  console.log(`\nFound ${tenants.length} tenants\n`);

  for (const tenant of tenants) {
    const hasOnboarding = tenant.onboarding && tenant.onboarding.steps;
    
    if (hasOnboarding) {
      summary.alreadyMigrated++;
      console.log(`✓ ${tenant.name} (${tenant.slug}) - already migrated`);
      continue;
    }

    if (dryRun) {
      console.log(`[DRY RUN] Would migrate: ${tenant.name} (${tenant.slug})`);
      summary.migrated++;
      continue;
    }

    // Mark all steps as completed for existing tenants
    tenant.onboarding = {
      steps: {
        profile: true,
        hours: true,
        courts: true,
        pricing: true,
        professors: true,
      },
      completedAt: new Date(),
    };

    await tenant.save();
    summary.migrated++;
    console.log(`✓ Migrated: ${tenant.name} (${tenant.slug})`);
  }

  return summary;
}

async function main(): Promise<void> {
  const dryRun = process.argv.includes('--dry-run');
  const mongoUri = process.env.MONGO_URI;

  if (!mongoUri) {
    throw new Error('MONGO_URI no está configurado');
  }

  console.log(`\n=== Migration: Onboarding status for existing tenants ===`);
  console.log(`Mode: ${dryRun ? 'DRY RUN' : 'LIVE'}\n`);

  await mongoose.connect(mongoUri, { dbName: process.env.MONGO_DB_NAME });

  try {
    const summary = await migrateOnboarding(dryRun);

    console.log(`\n=== Summary ===`);
    console.log(`Total tenants: ${summary.totalTenants}`);
    console.log(`Already migrated: ${summary.alreadyMigrated}`);
    console.log(`Migrated: ${summary.migrated}`);

    if (dryRun) {
      console.log(`\n⚠️  DRY RUN - No changes were made`);
      console.log(`Run without --dry-run to apply changes\n`);
    } else {
      console.log(`\n✅ Migration completed successfully\n`);
    }
  } catch (error) {
    console.error('\n❌ Migration failed:', error);
    process.exit(1);
  } finally {
    await mongoose.disconnect();
  }
}

main().catch((error) => {
  console.error('Fatal error:', error);
  process.exit(1);
});
