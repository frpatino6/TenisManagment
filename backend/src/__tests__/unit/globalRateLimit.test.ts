/**
 * Spec 013: el límite global de peticiones solo se apaga con RATE_LIMIT_DISABLED=true.
 */

import { afterEach, beforeEach, describe, expect, it, jest } from '@jest/globals';
import request from 'supertest';

describe('Rate limit global', () => {
  const originalEnv = { ...process.env };

  const loadApp = () => {
    let app: import('express').Application | undefined;
    jest.isolateModules(() => {
      app = require('../../presentation/server').app;
    });
    return app as import('express').Application;
  };

  const statuses = async (times: number) => {
    const app = loadApp();
    const results: number[] = [];
    for (let i = 0; i < times; i += 1) {
      results.push((await request(app).get('/health')).status);
    }
    return results;
  };

  beforeEach(() => {
    process.env.RATE_LIMIT_MAX = '2';
    delete process.env.RATE_LIMIT_DISABLED;
  });

  afterEach(() => {
    process.env = { ...originalEnv };
  });

  it.each(['development', 'test', 'production'])('limita en NODE_ENV=%s', async (nodeEnv) => {
    process.env.NODE_ENV = nodeEnv;

    expect(await statuses(3)).toEqual([200, 200, 429]);
  });

  it('no limita con RATE_LIMIT_DISABLED=true', async () => {
    process.env.RATE_LIMIT_DISABLED = 'true';

    expect(await statuses(3)).toEqual([200, 200, 200]);
  });
});
