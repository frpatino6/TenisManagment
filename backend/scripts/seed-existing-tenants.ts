/**
 * Seed: crea admin de tenant, profesor y estudiante por cada tenant existente, mas un super admin global.
 * Idempotente (getOrCreate por email). Actualiza tenants.adminUserId. Solo corre contra la base `tennis_mgmt`.
 * Requiere: MONGO_URI o SEED_MONGO_URI, FIREBASE_WEB_API_KEY, FIREBASE_PROJECT_ID, FIREBASE_PRIVATE_KEY, FIREBASE_CLIENT_EMAIL.
 * Uso: npm run seed:existing-tenants
 */

import dotenv from 'dotenv';
import path from 'path';
import axios from 'axios';
import mongoose, { Types } from 'mongoose';
import admin from 'firebase-admin';
import { AuthUserModel, UserRole } from '../src/infrastructure/database/models/AuthUserModel';
import { TenantModel } from '../src/infrastructure/database/models/TenantModel';
import { TenantAdminModel } from '../src/infrastructure/database/models/TenantAdminModel';
import { ProfessorModel } from '../src/infrastructure/database/models/ProfessorModel';
import { ProfessorTenantModel } from '../src/infrastructure/database/models/ProfessorTenantModel';
import { StudentModel } from '../src/infrastructure/database/models/StudentModel';
import { StudentTenantModel } from '../src/infrastructure/database/models/StudentTenantModel';
import { UserPreferencesModel } from '../src/infrastructure/database/models/UserPreferencesModel';

dotenv.config({ path: path.join(__dirname, '..', '.env') });

function requireSeedPassword(): string {
  const value = process.env.SEED_PASSWORD;
  if (!value) {
    throw new Error('Falta SEED_PASSWORD: define la contraseña de las cuentas de prueba antes de ejecutar el seed.');
  }
  return value;
}

const EXPECTED_DB = 'tennis_mgmt';
const PASSWORD = requireSeedPassword();
const EMAIL_DOMAIN = 'tennis.test';
const SIGNUP_URL = 'https://identitytoolkit.googleapis.com/v1/accounts:signUp';
const LOOKUP_URL = 'https://identitytoolkit.googleapis.com/v1/accounts:lookup';

interface CredentialRow {
  email: string;
  role: string;
  tenant: string;
  password: string;
}

function initFirebaseAdmin(): void {
  if (admin.apps.length > 0) return;
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const privateKey = process.env.FIREBASE_PRIVATE_KEY;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  if (!projectId || !privateKey || !clientEmail) {
    throw new Error('FIREBASE_PROJECT_ID, FIREBASE_PRIVATE_KEY and FIREBASE_CLIENT_EMAIL required');
  }
  admin.initializeApp({
    credential: admin.credential.cert({
      projectId,
      privateKey: privateKey.replace(/\\n/g, '\n'),
      clientEmail,
    } as admin.ServiceAccount),
    projectId,
  });
}

async function getOrCreateFirebaseUid(apiKey: string, email: string, displayName: string): Promise<string> {
  try {
    const res = await axios.post(`${SIGNUP_URL}?key=${apiKey}`, {
      email,
      password: PASSWORD,
      displayName,
      returnSecureToken: true,
    });
    if (!res.data?.localId) throw new Error('Firebase signUp did not return localId');
    return res.data.localId;
  } catch (err: unknown) {
    const msg = (err as { response?: { data?: { error?: { message?: string } } } })?.response?.data?.error?.message ?? '';
    if (!msg.includes('EMAIL_EXISTS')) throw err;
    const lookup = await axios.post(`${LOOKUP_URL}?key=${apiKey}`, { email });
    const uid: string = lookup.data?.users?.[0]?.localId ?? '';
    if (!uid) throw new Error(`Firebase lookup failed for ${email}`);
    await admin.auth().updateUser(uid, { password: PASSWORD });
    return uid;
  }
}

async function ensureUser(
  apiKey: string,
  email: string,
  role: UserRole,
  name: string,
): Promise<{ authId: Types.ObjectId; uid: string }> {
  const uid = await getOrCreateFirebaseUid(apiKey, email, name);
  await admin.auth().setCustomUserClaims(uid, { role });
  const auth = await AuthUserModel.findOneAndUpdate(
    { email },
    { $set: { email, role, name, firebaseUid: uid } },
    { upsert: true, new: true, setDefaultsOnInsert: true },
  );
  return { authId: auth._id as Types.ObjectId, uid };
}

async function seed(): Promise<void> {
  const mongoUri = process.env.SEED_MONGO_URI || process.env.MONGO_URI;
  const apiKey = process.env.FIREBASE_WEB_API_KEY;
  if (!mongoUri) throw new Error('MONGO_URI or SEED_MONGO_URI required in .env');
  if (!apiKey) throw new Error('FIREBASE_WEB_API_KEY required in .env');

  await mongoose.connect(mongoUri);
  const dbName = mongoose.connection.name;
  if (dbName !== EXPECTED_DB) {
    await mongoose.disconnect();
    throw new Error(`Connected DB is "${dbName}", expected "${EXPECTED_DB}". Aborting.`);
  }
  initFirebaseAdmin();

  const rows: CredentialRow[] = [];
  const tenants = await TenantModel.find({});
  console.log(`DB ${dbName}: ${tenants.length} tenants`);

  for (const [index, tenant] of tenants.entries()) {
    const n = index + 1;
    const slug = tenant.slug;
    const tenantId = tenant._id as Types.ObjectId;

    const adminEmail = `admin${n}@${EMAIL_DOMAIN}`;
    const adminName = `Admin ${tenant.name}`;
    const adminUser = await ensureUser(apiKey, adminEmail, 'tenant_admin', adminName);
    await TenantAdminModel.updateOne(
      { tenantId, adminUserId: adminUser.authId },
      { $set: { isActive: true } },
      { upsert: true },
    );
    await TenantModel.updateOne({ _id: tenantId }, { $set: { adminUserId: adminUser.authId } });
    rows.push({ email: adminEmail, role: 'tenant_admin', tenant: slug, password: PASSWORD });

    const profEmail = `prof${n}@${EMAIL_DOMAIN}`;
    const profName = `Profesor ${tenant.name}`;
    const profUser = await ensureUser(apiKey, profEmail, 'professor', profName);
    const professor = await ProfessorModel.findOneAndUpdate(
      { authUserId: profUser.authId },
      {
        $set: { name: profName, email: profEmail },
        $setOnInsert: { phone: '+57300123456', specialties: ['Pádel'], hourlyRate: 50_000, experienceYears: 5 },
      },
      { upsert: true, new: true },
    );
    await AuthUserModel.updateOne({ _id: profUser.authId }, { $set: { linkedId: professor._id } });
    await ProfessorTenantModel.updateOne(
      { professorId: professor._id, tenantId },
      { $set: { isActive: true } },
      { upsert: true },
    );
    rows.push({ email: profEmail, role: 'professor', tenant: slug, password: PASSWORD });

    const studentEmail = `est${n}@${EMAIL_DOMAIN}`;
    const studentName = `Estudiante ${tenant.name}`;
    const studentUser = await ensureUser(apiKey, studentEmail, 'student', studentName);
    const student = await StudentModel.findOneAndUpdate(
      { authUserId: studentUser.authId },
      {
        $set: { name: studentName, email: studentEmail, activeTenantId: tenantId },
        $setOnInsert: { membershipType: 'basic', balance: 0 },
      },
      { upsert: true, new: true },
    );
    await AuthUserModel.updateOne({ _id: studentUser.authId }, { $set: { linkedId: student._id } });
    await StudentTenantModel.updateOne(
      { studentId: student._id, tenantId },
      { $set: { isActive: true }, $setOnInsert: { balance: 0 } },
      { upsert: true },
    );
    await UserPreferencesModel.updateOne(
      { userId: studentUser.authId },
      { $addToSet: { favoriteTenants: tenantId }, $setOnInsert: { favoriteProfessors: [] } },
      { upsert: true },
    );
    rows.push({ email: studentEmail, role: 'student', tenant: slug, password: PASSWORD });
    console.log('Tenant listo:', slug);
  }

  const superEmail = `super@${EMAIL_DOMAIN}`;
  await ensureUser(apiKey, superEmail, 'super_admin', 'Super Admin');
  rows.push({ email: superEmail, role: 'super_admin', tenant: '-', password: PASSWORD });

  console.log('\n--- Seed listo ---');
  console.table(rows);
  await mongoose.disconnect();
}

seed().catch(async (e) => {
  console.error(e);
  await mongoose.disconnect().catch(() => undefined);
  process.exit(1);
});
