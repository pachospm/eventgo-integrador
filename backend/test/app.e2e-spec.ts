import { Test } from '@nestjs/testing';
import type { INestApplication } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { compare } from 'bcryptjs';
import { randomBytes, randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/config/configure-app';
import { PrismaService } from '../src/prisma/prisma.service';

describe('EventGo con PostgreSQL aislado', () => {
  let app: INestApplication<App>;
  let db: PrismaService;
  let token: string;
  const api = '/api/v1';
  const login = () => request(app.getHttpServer()).post(api + '/auth/login');
  const register = () =>
    request(app.getHttpServer()).post(api + '/auth/register');
  const get = (path: string, bearer = token) =>
    request(app.getHttpServer())
      .get(api + path)
      .set('Authorization', 'Bearer ' + bearer);
  const email = process.env.SEED_USER_EMAIL!;
  const password = process.env.SEED_USER_PASSWORD!;
  beforeAll(async () => {
    const url = new URL(process.env.DATABASE_URL!);
    if (
      url.host !== '127.0.0.1:55434' ||
      url.pathname !== '/eventgo_test' ||
      process.env.NODE_ENV !== 'test'
    )
      throw new Error('Usa npm run test:e2e con test-db.');
    const fixture = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();
    app = fixture.createNestApplication();
    configureApp(app);
    await app.init();
    db = app.get(PrismaService);
  });

  afterAll(async () => {
    await app?.close();
  });

  it('B01/B02 health y respuesta segura ante caída simulada', async () => {
    await get('/health').expect(200, { status: 'ok' });
    const probe = jest
      .spyOn(db, '$queryRaw')
      .mockRejectedValueOnce(new Error('privado'));
    try {
      const { text } = await get('/health').expect(503);
      expect(text).not.toContain('privado');
    } finally {
      probe.mockRestore();
    }
  });

  it('B03/B07 normaliza el correo y emite una sesión válida', async () => {
    const { body } = await login()
      .send({ email: ' ' + email.toUpperCase() + ' ', password })
      .expect(200);
    expect(body.expiresIn).toBe(900);
    expect(body.tokenType).toBe('Bearer');
    expect(body.user).toEqual({
      id: expect.any(Number),
      name: 'Valentina Ríos',
      email,
    });
    token = body.accessToken;
    await get('/auth/me').expect(200, body.user);
  });

  it('B04/B05 credenciales, campos, validación', async () => {
    const wrong = await login()
      .send({ email, password: password + ' ' })
      .expect(401);
    const missing = await login()
      .send({ email: 'otro@eventgo.local', password })
      .expect(401);
    expect(missing.body).toEqual(wrong.body);
    await login().send({ email: 'sin-arroba', password }).expect(400);
    await login().send({ email }).expect(400);
    await login().send({ email, password, unknown: true }).expect(400);
  });

  it('B06 rechaza tokens ausentes, inválidos y vencidos', async () => {
    await request(app.getHttpServer())
      .get(api + '/auth/me')
      .expect(401);
    await get('/auth/me', 'abc').expect(401);
    const expired = app.get(JwtService).sign({ sub: '1' }, { expiresIn: -1 });
    await get('/auth/me', expired).expect(401);
  });

  it('B08 protege el catálogo y no publica el detalle', async () => {
    await get('/events', 'invalid').expect(401);
    await request(app.getHttpServer())
      .get(api + '/categories')
      .expect(401);
    await get('/events/1').expect(404);
  });

  it('B09/B14 seed repetible y páginas sin solapamiento', async () => {
    expect(await db.user.count({ where: { demoKey: 'starter' } })).toBe(1);
    expect(
      await db.event.count({ where: { demoKey: { startsWith: 'starter-' } } }),
    ).toBe(12);
    const categories = await get('/categories').expect(200);
    expect(categories.body).toHaveLength(6);
    const { body } = await get('/events').expect(200);
    expect(body.meta).toEqual({ page: 1, limit: 10, total: 12, totalPages: 2 });
    expect(body.data[0]).toMatchObject({
      city: 'Bogotá',
      priceCop: 85000,
      currency: 'COP',
      category: { slug: 'musica' },
    });
    const second = await get('/events?page=2').expect(200);
    expect(
      new Set([...body.data, ...second.body.data].map((e) => e.id)).size,
    ).toBe(12);
  });

  it('B10 combina filtros y distingue false', async () => {
    const music = await db.category.findUniqueOrThrow({
      where: { slug: 'musica' },
    });
    const { body } = await get(
      '/events?categoryId=' + music.id + '&featured=true&search=FESTIVAL',
    ).expect(200);
    expect(body.data).toHaveLength(1);
    expect(body.data[0].title).toBe('Festival Neón Andino');
    const other = await get('/events?featured=false').expect(200);
    expect(other.body.meta.total).toBe(9);
    expect(
      other.body.data.every((e: { featured: boolean }) => !e.featured),
    ).toBe(true);
  });

  it('B11 valida los parámetros', async () => {
    for (const param of [
      'page=0',
      'page=1.5',
      'limit=51',
      'categoryId=x',
      'featured=0',
      'limit=',
      'extra=1',
      'search=' + 'x'.repeat(101),
    ]) {
      await get('/events?' + param).expect(400);
    }
  });

  it('B12/B13 excluye vencidos, borradores y cancelados', async () => {
    for (const status of ['PUBLISHED', 'DRAFT', 'CANCELLED'] as const) {
      const demoKey = 'oculto-' + status;
      const startsAt = new Date(
        Date.now() + (status === 'PUBLISHED' ? -1 : 1) * 86400000,
      );
      const { id: categoryId } = await db.category.findFirstOrThrow();
      await db.event.upsert({
        where: { demoKey },
        update: { startsAt },
        create: {
          startsAt,
          categoryId,
          status,
          demoKey,
          title: 'invisible',
          description: 'prueba',
          location: 'test',
          capacity: 1,
          priceCop: 0,
        },
      });
    }
    for (const term of ['invisible', '%25', 'sin-resultados']) {
      const { body } = await get('/events?search=' + term).expect(200);
      expect(body.data).toEqual([]);
      expect(body.meta.total).toBe(0);
    }
  });
  it('registra, emite una sesión y conserva la cuenta ante un correo repetido', async () => {
    const address = randomUUID() + '@example.test';
    const secret = ' ' + randomBytes(12).toString('hex') + ' ';
    const { body, text } = await register()
      .send({
        name: '  Sofía   Torres ',
        email: ' ' + address.toUpperCase() + ' ',
        password: secret,
      })
      .expect('Cache-Control', 'no-store')
      .expect(201);
    expect(body.user).toEqual({
      id: expect.any(Number),
      name: 'Sofía Torres',
      email: address,
    });
    expect(text).not.toContain(secret);
    expect(body.tokenType).toBe('Bearer');
    await get('/auth/me', body.accessToken).expect(200, body.user);
    const row = await db.user.findUniqueOrThrow({ where: { email: address } });
    expect(row.demoKey).toBeNull();
    expect(await compare(secret, row.passwordHash)).toBe(true);
    expect(text).not.toContain(row.passwordHash);
    await register()
      .send({ name: 'Otra persona', email: address, password })
      .expect(409);
    const loggedIn = await login()
      .send({ email: address, password: secret })
      .expect(200);
    expect(loggedIn.body.user).toEqual(body.user);
  });

  it('rechaza registros inválidos antes de guardar la cuenta', async () => {
    const fields = {
      name: 'Sofía',
      email: randomUUID() + '@example.test',
      password,
    };
    for (const invalid of [
      { name: '  ' },
      { name: 'a'.repeat(81) },
      { email: 'sin-arroba' },
      { password: 'x'.repeat(7) },
      { password: ' '.repeat(8) },
      { password: 'ñ'.repeat(37) },
      { demoKey: 'starter' },
    ]) {
      await register()
        .send({ ...fields, ...invalid })
        .expect(400);
    }
    expect(
      await db.user.findUnique({ where: { email: fields.email } }),
    ).toBeNull();
  });

  it('B15 limita por separado los intentos de inicio de sesión y registro', async () => {
    for (const endpoint of [login, register]) {
      const { headers } = await endpoint().send({}).expect(400);
      expect(headers['x-ratelimit-limit']).toBe('10');
      const remaining = Number(headers['x-ratelimit-remaining']);
      for (let i = 0; i < remaining; i++) await endpoint().send({}).expect(400);
      await endpoint().send({}).expect(429);
    }
  });
});
