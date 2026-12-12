// El destino de escritura es fijo y exclusivo del servicio test-db.
const { execFileSync } = require('node:child_process');
const { randomBytes } = require('node:crypto');
const { readFileSync } = require('node:fs');
const { parseEnv } = require('node:util');

const { DB_PASSWORD } = parseEnv(readFileSync('../.env', 'utf8'));
if (!DB_PASSWORD) throw new Error('Falta DB_PASSWORD en .env de la raíz');
const env = {
  ...process.env,
  NODE_ENV: 'test',
  DATABASE_URL:
    'postgresql://tester:' +
    encodeURIComponent(DB_PASSWORD) +
    '@127.0.0.1:55434/eventgo_test?schema=public&connect_timeout=3',
  JWT_SECRET: randomBytes(32).toString('hex'),
  JWT_EXPIRES_IN: '15m',
  SEED_USER_EMAIL: 'tests@example.test',
  SEED_USER_PASSWORD: randomBytes(16).toString('hex'),
};
function run(...args) {
  execFileSync(process.execPath, args, { env, stdio: 'inherit' });
}
run('node_modules/prisma/build/index.js', 'migrate', 'deploy');
for (let i = 0; i < 2; i++) run('--import', 'tsx', 'prisma/seed.ts');
if (process.argv[2] === '--serve') {
  // Para la prueba de registro en el emulador, sin escribir en la base del curso.
  Object.assign(process.env, env, { HOST: '127.0.0.1', PORT: '3012' });
  require('../dist/main.js');
  return;
}
run(
  '--experimental-vm-modules',
  'node_modules/jest/bin/jest.js',
  '--runInBand',
  '--config',
  'test/jest-e2e.json',
  ...process.argv.slice(2),
);
