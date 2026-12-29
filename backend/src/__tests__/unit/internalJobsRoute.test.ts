/**
 * Spec 006: ruta interna POST /internal/jobs/send-reminders (401 sin secreto,
 * fallo cerrado sin JOBS_SECRET y 200 con conteos usando el secreto correcto).
 */
import { describe, it, beforeEach, expect, jest } from '@jest/globals';
import express from 'express';
import request from 'supertest';
import internalRoutes from '../../presentation/routes/internal';
import { config } from '../../infrastructure/config';
import {
  createNotifyExpiredMatchesUseCase,
  createSendRemindersUseCase,
} from '../../infrastructure/di/notificationsFactory';

jest.mock('../../infrastructure/di/notificationsFactory', () => ({
  createSendRemindersUseCase: jest.fn(),
  createNotifyExpiredMatchesUseCase: jest.fn(),
  createNotificationPort: jest.fn(),
}));

const SECRET = 'test-jobs-secret-0123456789abcdef0123456789abcdef';

const buildApp = () => {
  const app = express();
  app.use(internalRoutes);
  return app;
};

describe('POST /internal/jobs/send-reminders', () => {
  let app: express.Application;
  let jobsConfig: { secret: string | undefined };

  beforeEach(() => {
    app = buildApp();
    jobsConfig = config.jobs as { secret: string | undefined };
    jobsConfig.secret = SECRET;
    (createSendRemindersUseCase as unknown as jest.Mock).mockReturnValue({
      execute: jest
        .fn()
        .mockResolvedValue({ selected: 1, claimed: 1, sent: 1, failed: 0, skipped: 0 }),
    });
  });

  it('responde 401 sin el header de secreto y no ejecuta el job', async () => {
    const response = await request(app).post('/jobs/send-reminders');

    expect(response.status).toBe(401);
    expect(response.body).toEqual({ success: false, message: 'No autorizado' });
    expect(createSendRemindersUseCase).not.toHaveBeenCalled();
  });

  it('responde 401 con un secreto incorrecto', async () => {
    const response = await request(app)
      .post('/jobs/send-reminders')
      .set('x-jobs-secret', 'secreto-equivocado');

    expect(response.status).toBe(401);
    expect(createSendRemindersUseCase).not.toHaveBeenCalled();
  });

  it('responde 401 en ráfagas sin secreto sin agotar el rate limit', async () => {
    for (let index = 0; index < 12; index += 1) {
      const response = await request(app).post('/jobs/send-reminders');

      expect(response.status).toBe(401);
      expect(response.body).toEqual({ success: false, message: 'No autorizado' });
    }
    expect(createSendRemindersUseCase).not.toHaveBeenCalled();
  });

  it('responde 200 con los conteos cuando el secreto es correcto', async () => {
    const response = await request(app)
      .post('/jobs/send-reminders')
      .set('x-jobs-secret', SECRET);

    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      success: true,
      data: { selected: 1, claimed: 1, sent: 1, failed: 0, skipped: 0 },
      message: 'Recordatorios procesados',
    });
    expect(createSendRemindersUseCase).toHaveBeenCalledTimes(1);
  });

  it('falla cerrado cuando JOBS_SECRET no está configurado', async () => {
    jobsConfig.secret = undefined;

    const response = await request(app)
      .post('/jobs/send-reminders')
      .set('x-jobs-secret', SECRET);

    expect(response.status).toBe(401);
    expect(createSendRemindersUseCase).not.toHaveBeenCalled();
  });

  it('responde 500 con formato del proyecto cuando el caso de uso falla', async () => {
    (createSendRemindersUseCase as unknown as jest.Mock).mockReturnValue({
      execute: jest.fn().mockRejectedValue(new Error('Fallo de base de datos')),
    });

    const response = await request(app)
      .post('/jobs/send-reminders')
      .set('x-jobs-secret', SECRET);

    expect(response.status).toBe(500);
    expect(response.body).toEqual({
      success: false,
      message: 'No se pudieron procesar los recordatorios',
    });
    expect(response.body.message).not.toContain('base de datos');
  });
});

describe('POST /internal/jobs/notify-expired-matches', () => {
  let app: express.Application;
  let jobsConfig: { secret: string | undefined };

  beforeEach(() => {
    app = buildApp();
    jobsConfig = config.jobs as { secret: string | undefined };
    jobsConfig.secret = SECRET;
    (createNotifyExpiredMatchesUseCase as unknown as jest.Mock).mockReturnValue({
      execute: jest
        .fn()
        .mockResolvedValue({ selected: 2, claimed: 2, sent: 1, failed: 0, skipped: 1 }),
    });
  });

  it('responde 401 sin el header de secreto y no ejecuta el job', async () => {
    const response = await request(app).post('/jobs/notify-expired-matches');

    expect(response.status).toBe(401);
    expect(response.body).toEqual({ success: false, message: 'No autorizado' });
    expect(createNotifyExpiredMatchesUseCase).not.toHaveBeenCalled();
  });

  it('responde 200 con los conteos cuando el secreto es correcto', async () => {
    const response = await request(app)
      .post('/jobs/notify-expired-matches')
      .set('x-jobs-secret', SECRET);

    expect(response.status).toBe(200);
    expect(response.body).toEqual({
      success: true,
      data: { selected: 2, claimed: 2, sent: 1, failed: 0, skipped: 1 },
      message: 'Avisos de partidos procesados',
    });
    expect(createNotifyExpiredMatchesUseCase).toHaveBeenCalledTimes(1);
  });

  it('responde 500 con formato del proyecto cuando el caso de uso falla', async () => {
    (createNotifyExpiredMatchesUseCase as unknown as jest.Mock).mockReturnValue({
      execute: jest.fn().mockRejectedValue(new Error('Fallo de base de datos')),
    });

    const response = await request(app)
      .post('/jobs/notify-expired-matches')
      .set('x-jobs-secret', SECRET);

    expect(response.status).toBe(500);
    expect(response.body).toEqual({
      success: false,
      message: 'No se pudieron procesar los avisos de partidos',
    });
    expect(response.body.message).not.toContain('base de datos');
  });
});
