/**
 * Spec 008: configuración de cobros online (Wompi) por API.
 */
jest.mock('../../application/middleware/firebaseAuth', () => ({
  firebaseAuthMiddleware: async (req: any, res: any, next: any) => {
    const { AuthUserModel } = require('../../infrastructure/database/models/AuthUserModel');
    const user = await AuthUserModel.findOne({ firebaseUid: req.headers['x-test-uid'] });
    if (!user) return res.status(401).json({ error: 'Invalid token' });
    req.user = { id: user._id.toString(), role: user.role, uid: user.firebaseUid };
    next();
  },
}));

import { describe, it, beforeAll, beforeEach, afterAll, expect, jest } from '@jest/globals';
import express from 'express';
import request from 'supertest';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose, { Types } from 'mongoose';
import tenantRoutes from '../../presentation/routes/tenant';
import adminRoutes from '../../presentation/routes/admin';
import { AuthUserModel } from '../../infrastructure/database/models/AuthUserModel';
import { TenantAdminModel } from '../../infrastructure/database/models/TenantAdminModel';
import { TenantModel } from '../../infrastructure/database/models/TenantModel';
import { AuditLogModel } from '../../infrastructure/database/models/AuditLogModel';
import { SecretCipher } from '../../infrastructure/services/SecretCipher';
import { hideSecrets } from '../../presentation/jsonReplacer';
import { Logger } from '../../infrastructure/services/Logger';
import { config } from '../../infrastructure/config';

const PUB_KEY = 'pub_test_abc123';
const INTEGRITY_KEY = 'test_integrity_abc123';
const EVENTS_KEY = 'test_events_abc123';

describe('Configuración de pagos Wompi (spec 008)', () => {
  let mongo: MongoMemoryServer;
  let clubId: Types.ObjectId;
  let clubB: Types.ObjectId;
  const app = express();
  app.set('json replacer', hideSecrets);
  app.use(express.json());
  app.use('/api/tenant', tenantRoutes);
  app.use('/api/admin', adminRoutes);

  const adminHeaders = (club: Types.ObjectId = clubId) => ({
    'x-test-uid': 'admin-1',
    'x-tenant-id': club.toString(),
  });
  const superHeaders = { 'x-test-uid': 'super-1' };
  const studentHeaders = (club: Types.ObjectId = clubId) => ({
    'x-test-uid': 'student-1',
    'x-tenant-id': club.toString(),
  });

  beforeAll(async () => {
    mongo = await MongoMemoryServer.create();
    await mongoose.connect(mongo.getUri());
  });

  beforeEach(async () => {
    await Promise.all([
      AuthUserModel.deleteMany({}),
      TenantAdminModel.deleteMany({}),
      TenantModel.deleteMany({}),
      AuditLogModel.deleteMany({}),
    ]);

    const superAdmin = await AuthUserModel.create({
      email: 'super@test.com',
      name: 'Super',
      role: 'super_admin',
      firebaseUid: 'super-1',
    });
    const admin = await AuthUserModel.create({
      email: 'admin@test.com',
      name: 'Admin',
      role: 'tenant_admin',
      firebaseUid: 'admin-1',
    });
    await AuthUserModel.create({
      email: 'student@test.com',
      name: 'Student',
      role: 'student',
      firebaseUid: 'student-1',
    });

    const club = await TenantModel.create({
      name: 'Club A',
      slug: 'club-a',
      adminUserId: admin._id,
      isActive: true,
    });
    clubId = club._id;
    await TenantAdminModel.create({ tenantId: club._id, adminUserId: admin._id, isActive: true });

    const other = await TenantModel.create({
      name: 'Club B',
      slug: 'club-b',
      adminUserId: superAdmin._id,
      isActive: true,
    });
    clubB = other._id;
  });

  afterAll(async () => {
    await mongoose.disconnect();
    await mongo.stop();
  });

  it('GET/PUT requiere autenticación (401) y rol tenant_admin (403)', async () => {
    const noAuth = await request(app).get('/api/tenant/payment-settings');
    expect(noAuth.status).toBe(401);

    const noAuthPut = await request(app)
      .put('/api/tenant/payment-settings')
      .send({ enableOnlinePayments: false });
    expect(noAuthPut.status).toBe(401);

    const forbidden = await request(app)
      .get('/api/tenant/payment-settings')
      .set(studentHeaders());
    expect(forbidden.status).toBe(403);

    const forbiddenPut = await request(app)
      .put('/api/tenant/payment-settings')
      .set(studentHeaders())
      .send({ enableOnlinePayments: false });
    expect(forbiddenPut.status).toBe(403);
  });

  it('guarda llaves Wompi cifradas y responde solo el estado sin secretos', async () => {
    const res = await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({
        pubKey: PUB_KEY,
        integrityKey: INTEGRITY_KEY,
        eventsKey: EVENTS_KEY,
        isTest: true,
        enableOnlinePayments: true,
      });

    expect(res.status).toBe(200);
    expect(res.body).toEqual({
      configured: true,
      isTest: true,
      enabled: true,
      status: 'ready',
    });
    expect(JSON.stringify(res.body)).not.toContain(INTEGRITY_KEY);
    expect(JSON.stringify(res.body)).not.toContain(EVENTS_KEY);

    const stored = await TenantModel.findById(clubId).lean();
    const wompi = stored?.config?.payments?.wompi;
    expect(wompi?.integrityKey?.startsWith('v1:')).toBe(true);
    expect(wompi?.eventsKey?.startsWith('v1:')).toBe(true);
    expect(wompi?.integrityKey).not.toContain(INTEGRITY_KEY);
    expect(wompi?.eventsKey).not.toContain(EVENTS_KEY);

    const cipher = new SecretCipher();
    expect(cipher.decrypt(wompi?.integrityKey as string)).toBe(INTEGRITY_KEY);
    expect(cipher.decrypt(wompi?.eventsKey as string)).toBe(EVENTS_KEY);
    expect(stored?.config?.payments?.updatedBy).toBeTruthy();
    expect(stored?.config?.payments?.updatedAt).toBeInstanceOf(Date);

    const audit = await AuditLogModel.find({ action: 'tenant.payment_settings_updated' });
    expect(audit).toHaveLength(1);
    expect(JSON.stringify(audit[0].meta)).not.toContain(EVENTS_KEY);
    expect(JSON.stringify(audit[0].meta)).not.toContain(INTEGRITY_KEY);

    const getRes = await request(app)
      .get('/api/tenant/payment-settings')
      .set(adminHeaders());
    expect(getRes.status).toBe(200);
    expect(getRes.body).toEqual({
      configured: true,
      isTest: true,
      enabled: true,
      status: 'ready',
    });
  });

  it('rechaza llaves inválidas con 400 y mensaje en español', async () => {
    const res = await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({ pubKey: 'clave-mala', integrityKey: 'mala', eventsKey: 'mala', isTest: true });

    expect(res.status).toBe(400);
    expect(res.body.message).toMatch(/llave|válida/i);

    const tenantRes = await request(app)
      .put('/api/tenant/me')
      .set(adminHeaders())
      .send({
        config: {
          payments: {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: { pubKey: PUB_KEY, integrityKey: 'bad', eventsKey: EVENTS_KEY, isTest: true },
          },
        },
      });
    expect(tenantRes.status).toBe(400);
    expect(tenantRes.body.message).toMatch(/integridad/i);

    const adminRes = await request(app)
      .put(`/api/admin/tenants/${clubId.toString()}`)
      .set(superHeaders)
      .send({
        config: {
          payments: {
            wompi: { pubKey: PUB_KEY, integrityKey: INTEGRITY_KEY, eventsKey: 'bad', isTest: true },
          },
        },
      });
    expect(adminRes.status).toBe(400);
    expect(adminRes.body.message).toMatch(/eventos/i);
  });

  it('no permite activar cobro online sin configuración completa', async () => {
    const res = await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({ pubKey: PUB_KEY, isTest: true, enableOnlinePayments: true });

    expect(res.status).toBe(400);
    const tenant = await TenantModel.findById(clubId).lean();
    expect(tenant?.config?.payments?.enableOnlinePayments).not.toBe(true);
  });

  it('actualizar sin llaves (o con llaves enmascaradas) conserva las existentes', async () => {
    await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({
        pubKey: PUB_KEY,
        integrityKey: INTEGRITY_KEY,
        eventsKey: EVENTS_KEY,
        isTest: true,
        enableOnlinePayments: true,
      });

    const res = await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({
        integrityKey: '••••••••',
        eventsKey: '••••••••',
        isTest: true,
        enableOnlinePayments: true,
      });
    expect(res.status).toBe(200);

    const cipher = new SecretCipher();
    const stored = await TenantModel.findById(clubId).lean();
    const wompi = stored?.config?.payments?.wompi;
    expect(cipher.decrypt(wompi?.integrityKey as string)).toBe(INTEGRITY_KEY);
    expect(cipher.decrypt(wompi?.eventsKey as string)).toBe(EVENTS_KEY);

    const tenantRes = await request(app)
      .put('/api/tenant/me')
      .set(adminHeaders())
      .send({
        config: {
          payments: {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: { pubKey: 'pub_test_nueva', isTest: true },
          },
          logo: 'https://example.com/logo.png',
        },
      });
    expect(tenantRes.status).toBe(200);
    expect(tenantRes.body.config.logo).toBe('https://example.com/logo.png');
    expect(JSON.stringify(tenantRes.body)).not.toContain(INTEGRITY_KEY);
    expect(JSON.stringify(tenantRes.body)).not.toContain(EVENTS_KEY);

    const after = await TenantModel.findById(clubId).lean();
    expect(after?.config?.payments?.wompi?.pubKey).toBe('pub_test_nueva');
    expect(cipher.decrypt(after?.config?.payments?.wompi?.integrityKey as string)).toBe(
      INTEGRITY_KEY,
    );
    expect(cipher.decrypt(after?.config?.payments?.wompi?.eventsKey as string)).toBe(EVENTS_KEY);
  });

  it('PUT /api/tenant/me y /api/admin/tenants/:id cifran llaves y omiten secretos en respuestas', async () => {
    const tenantRes = await request(app)
      .put('/api/tenant/me')
      .set(adminHeaders())
      .send({
        config: {
          payments: {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: {
              pubKey: PUB_KEY,
              integrityKey: INTEGRITY_KEY,
              eventsKey: EVENTS_KEY,
              isTest: true,
            },
          },
        },
      });
    expect(tenantRes.status).toBe(200);
    expect(JSON.stringify(tenantRes.body)).not.toContain(INTEGRITY_KEY);
    expect(JSON.stringify(tenantRes.body)).not.toContain(EVENTS_KEY);

    const adminRes = await request(app)
      .put(`/api/admin/tenants/${clubId.toString()}`)
      .set(superHeaders)
      .send({
        config: {
          payments: {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: {
              pubKey: PUB_KEY,
              integrityKey: INTEGRITY_KEY,
              eventsKey: EVENTS_KEY,
              isTest: true,
            },
          },
        },
      });
    expect(adminRes.status).toBe(200);
    expect(JSON.stringify(adminRes.body)).not.toContain(INTEGRITY_KEY);
    expect(JSON.stringify(adminRes.body)).not.toContain(EVENTS_KEY);
    expect(adminRes.body.config.payments.wompi).toMatchObject({
      pubKey: PUB_KEY,
      isTest: true,
      configured: true,
    });

    const stored = await TenantModel.findById(clubId).lean();
    expect(stored?.config?.payments?.wompi?.integrityKey?.startsWith('v1:')).toBe(true);
    expect(stored?.config?.payments?.wompi?.eventsKey?.startsWith('v1:')).toBe(true);

    const getAdmin = await request(app)
      .get(`/api/admin/tenants/${clubId.toString()}`)
      .set(superHeaders);
    expect(getAdmin.status).toBe(200);
    expect(JSON.stringify(getAdmin.body)).not.toContain(INTEGRITY_KEY);
    expect(JSON.stringify(getAdmin.body)).not.toContain(EVENTS_KEY);

    const getMe = await request(app).get('/api/tenant/me').set({ 'x-test-uid': 'admin-1' });
    expect(getMe.status).toBe(200);
    expect(JSON.stringify(getMe.body)).not.toContain(INTEGRITY_KEY);
    expect(JSON.stringify(getMe.body)).not.toContain(EVENTS_KEY);
  });

  it('un club no puede leer ni escribir la configuración de otro', async () => {
    const res = await request(app)
      .get('/api/tenant/payment-settings')
      .set(adminHeaders(clubB));
    expect(res.status).toBe(403);

    const putRes = await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders(clubB))
      .send({ enableOnlinePayments: false });
    expect(putRes.status).toBe(403);
  });

  it('marca pendiente de configurar un club activo sin eventsKey', async () => {
    await TenantModel.updateOne(
      { _id: clubId },
      {
        $set: {
          'config.payments': {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: { pubKey: PUB_KEY, integrityKey: 'test_integrity_abc', isTest: true },
          },
        },
      },
    );

    const res = await request(app)
      .get('/api/tenant/payment-settings')
      .set(adminHeaders());
    expect(res.status).toBe(200);
    expect(res.body).toEqual({
      configured: false,
      isTest: true,
      enabled: false,
      status: 'pending_configuration',
    });
  });

  it('guardar configuración con payments null no da 400 ni cambia las llaves', async () => {
    await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({
        pubKey: PUB_KEY,
        integrityKey: INTEGRITY_KEY,
        eventsKey: EVENTS_KEY,
        isTest: true,
        enableOnlinePayments: true,
      });

    const tenantRes = await request(app)
      .put('/api/tenant/me')
      .set(adminHeaders())
      .send({
        config: { logo: 'https://example.com/logo.png', payments: null },
      });
    expect(tenantRes.status).toBe(200);
    expect(tenantRes.body.config.logo).toBe('https://example.com/logo.png');
    expect(tenantRes.body.config.payments).toMatchObject({
      enableOnlinePayments: true,
      onlinePaymentsStatus: 'ready',
    });

    const adminRes = await request(app)
      .put(`/api/admin/tenants/${clubId.toString()}`)
      .set(superHeaders)
      .send({
        name: 'Club A',
        config: { website: 'https://club-a.com', payments: null },
      });
    expect(adminRes.status).toBe(200);
    expect(adminRes.body.config.website).toBe('https://club-a.com');

    const cipher = new SecretCipher();
    const stored = await TenantModel.findById(clubId).lean();
    const wompi = stored?.config?.payments?.wompi;
    expect(wompi?.pubKey).toBe(PUB_KEY);
    expect(cipher.decrypt(wompi?.integrityKey as string)).toBe(INTEGRITY_KEY);
    expect(cipher.decrypt(wompi?.eventsKey as string)).toBe(EVENTS_KEY);
  });

  it('updateOperatingHours no registra llaves de pagos en los logs', async () => {
    await request(app)
      .put('/api/tenant/payment-settings')
      .set(adminHeaders())
      .send({
        pubKey: PUB_KEY,
        integrityKey: INTEGRITY_KEY,
        eventsKey: EVENTS_KEY,
        isTest: true,
        enableOnlinePayments: true,
      });

    const logged: string[] = [];
    const infoSpy = jest
      .spyOn(Logger.prototype, 'info')
      .mockImplementation((msg: string, fields?: Record<string, unknown>) => {
        logged.push(JSON.stringify({ msg, fields }));
      });

    try {
      const res = await request(app)
        .put('/api/tenant/operating-hours')
        .set(adminHeaders())
        .send({
          schedule: [{ dayOfWeek: 1, open: '08:00', close: '20:00' }],
        });
      expect(res.status).toBe(200);
    } finally {
      infoSpy.mockRestore();
    }

    const output = logged.join('\n');
    expect(output).not.toContain(INTEGRITY_KEY);
    expect(output).not.toContain(EVENTS_KEY);
    expect(output).not.toContain('integrityKey');
    expect(output).not.toContain('eventsKey');
  });

  it('GET→PUT con eco saneado conserva pending_configuration y las llaves legadas cifradas', async () => {
    await TenantModel.updateOne(
      { _id: clubId },
      {
        $set: {
          'config.payments': {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: {
              pubKey: PUB_KEY,
              integrityKey: 'test_integrity_legacy',
              isTest: true,
            },
          },
        },
      },
    );

    const getMe = await request(app).get('/api/tenant/me').set({ 'x-test-uid': 'admin-1' });
    expect(getMe.status).toBe(200);
    expect(getMe.body.config.payments).toMatchObject({
      enableOnlinePayments: false,
      onlinePaymentsStatus: 'pending_configuration',
    });

    const putMe = await request(app)
      .put('/api/tenant/me')
      .set(adminHeaders())
      .send({ config: getMe.body.config });
    expect(putMe.status).toBe(200);
    expect(putMe.body.config.payments).toMatchObject({
      onlinePaymentsStatus: 'pending_configuration',
    });

    const adminGet = await request(app)
      .get(`/api/admin/tenants/${clubId.toString()}`)
      .set(superHeaders);
    expect(adminGet.status).toBe(200);
    expect(adminGet.body.config.payments).toMatchObject({
      enableOnlinePayments: false,
      onlinePaymentsStatus: 'pending_configuration',
    });

    const adminPut = await request(app)
      .put(`/api/admin/tenants/${clubId.toString()}`)
      .set(superHeaders)
      .send({ config: adminGet.body.config });
    expect(adminPut.status).toBe(200);
    expect(adminPut.body.config.payments).toMatchObject({
      onlinePaymentsStatus: 'pending_configuration',
    });

    const cipher = new SecretCipher();
    const stored = await TenantModel.findById(clubId).lean();
    expect(stored?.config?.payments?.enableOnlinePayments).toBe(true);
    expect(stored?.config?.payments?.wompi?.pubKey).toBe(PUB_KEY);
    expect(stored?.config?.payments?.wompi?.integrityKey?.startsWith('v1:')).toBe(true);
    expect(cipher.decrypt(stored?.config?.payments?.wompi?.integrityKey as string)).toBe(
      'test_integrity_legacy',
    );
  });

  it('revierte el alta del club si falla el guardado de llaves de pago', async () => {
    const originalKey = config.payments.secretsKey;
    (config.payments as { secretsKey?: string }).secretsKey = undefined;
    try {
      const res = await request(app)
        .post('/api/admin/tenants')
        .set(superHeaders)
        .send({
          name: 'Club Sin Clave',
          adminEmail: 'sinclave@test.com',
          adminName: 'Admin Sin Clave',
          config: {
            payments: {
              enableOnlinePayments: true,
              activeProvider: 'wompi',
              wompi: {
                pubKey: PUB_KEY,
                integrityKey: INTEGRITY_KEY,
                eventsKey: EVENTS_KEY,
                isTest: true,
              },
            },
          },
        });

      expect(res.status).toBe(500);
      expect(await TenantModel.findOne({ name: 'Club Sin Clave' })).toBeNull();
      expect(await AuthUserModel.findOne({ email: 'sinclave@test.com' })).toBeNull();
      expect(await TenantAdminModel.countDocuments({})).toBe(1);
    } finally {
      (config.payments as { secretsKey?: string }).secretsKey = originalKey;
    }
  });

  it('rechaza crear club con cobro online incompleto sin persistir nada', async () => {
    const res = await request(app)
      .post('/api/admin/tenants')
      .set(superHeaders)
      .send({
        name: 'Club Incompleto',
        adminEmail: 'incompleto@test.com',
        adminName: 'Admin Incompleto',
        config: {
          payments: {
            enableOnlinePayments: true,
            activeProvider: 'wompi',
            wompi: { pubKey: PUB_KEY, isTest: true },
          },
        },
      });

    expect(res.status).toBe(400);
    expect(res.body.message).toMatch(/tres llaves/i);
    expect(await TenantModel.findOne({ name: 'Club Incompleto' })).toBeNull();
    expect(await AuthUserModel.findOne({ email: 'incompleto@test.com' })).toBeNull();
  });
});
