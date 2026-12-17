/**
 * Apertura del historial de saldo. Sin --apply solo informa y no escribe nada.
 * Requiere: MONGO_URI (y MONGO_DB_NAME si aplica).
 * Uso: npm run balance:opening
 *      npm run balance:opening -- --apply [--keep=stored|calculated]
 */

import 'dotenv/config';
import mongoose from 'mongoose';
import { z } from 'zod';
import { BalanceService } from '../application/services/BalanceService';
import { config } from '../infrastructure/config';
import { BalanceMovementModel } from '../infrastructure/database/models/BalanceMovementModel';
import { StudentTenantModel } from '../infrastructure/database/models/StudentTenantModel';
import { MongoBalanceMovementRepository } from '../infrastructure/repositories/MongoBalanceMovementRepository';
import { runBalanceOpening, StoredBalance } from './balanceOpening';

const ArgsSchema = z.union([
  z.tuple([]),
  z.tuple([z.literal('--apply')]),
  z.tuple([z.literal('--apply'), z.enum(['--keep=stored', '--keep=calculated'])]),
]);

async function listStoredBalances(): Promise<StoredBalance[]> {
  const docs = await StudentTenantModel.find({}, { tenantId: 1, studentId: 1, balance: 1 })
    .sort({ tenantId: 1, studentId: 1 })
    .lean();
  return docs.map((doc) => ({
    tenantId: doc.tenantId.toString(),
    studentId: doc.studentId.toString(),
    balance: doc.balance ?? 0,
  }));
}

async function main(): Promise<void> {
  const [applyArg, keepArg] = ArgsSchema.parse(process.argv.slice(2));
  const apply = applyArg !== undefined;
  const keep =
    keepArg === undefined ? undefined : keepArg === '--keep=stored' ? 'stored' : 'calculated';

  await mongoose.connect(config.mongoUri, {
    dbName: config.mongoDbName,
    autoIndex: false,
    autoCreate: false,
  });
  if (apply) await BalanceMovementModel.createIndexes();

  const movements = new MongoBalanceMovementRepository();
  const result = await runBalanceOpening(
    { listStoredBalances, balances: new BalanceService(movements), movements },
    { apply, keep },
  );

  console.log(`Base: ${mongoose.connection.name} | modo: ${apply ? 'apply' : 'informe'}`);
  console.table(result.rows);
  console.log(`Alumnos revisados: ${result.rows.length} | descuadrados: ${result.mismatches.length}`);
  if (apply) {
    console.log(
      `Ajustes: ${result.adjustmentsCreated} | aperturas: ${result.openingsCreated} | ya existentes: ${result.openingsAlreadyDone}`,
    );
  }
}

main()
  .catch((error: Error) => {
    console.error(error.message);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
