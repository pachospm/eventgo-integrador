import { ServiceUnavailableException } from '@nestjs/common';
import { HealthService } from './health.service';
import type { PrismaService } from '../prisma/prisma.service';
import { validateEnvironment } from '../config/environment';

it('oculta los detalles de conexión si la base falla', async () => {
  const db = {
    $queryRaw: jest.fn().mockRejectedValue(new Error('dato privado')),
  };
  const health = new HealthService(db as unknown as PrismaService);
  await expect(health.check()).rejects.toThrow(ServiceUnavailableException);
  await expect(health.check()).rejects.not.toThrow('dato privado');
});

it('rechaza secretos ausentes y vencimientos sin unidad', () => {
  const env = { DATABASE_URL: 'postgresql://localhost/example' };
  expect(() => validateEnvironment(env)).toThrow('JWT_SECRET');
  expect(() =>
    validateEnvironment({
      ...env,
      JWT_SECRET: 'x'.repeat(40),
      JWT_EXPIRES_IN: '900',
    }),
  ).toThrow('JWT_EXPIRES_IN');
});
