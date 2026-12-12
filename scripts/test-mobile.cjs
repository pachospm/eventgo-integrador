// La prueba recibe solo la cuenta demo. El .env completo contiene secretos del servidor.
const { spawnSync } = require('node:child_process');
const {
  mkdtempSync,
  readFileSync,
  writeFileSync,
  rmSync,
  rmdirSync,
} = require('node:fs');
const { tmpdir } = require('node:os');
const { join } = require('node:path');
const { parseEnv } = require('node:util');

const root = join(__dirname, '..');
const env = parseEnv(readFileSync(join(root, 'backend/.env'), 'utf8'));
if (
  env.NODE_ENV !== 'development' ||
  !env.SEED_USER_EMAIL ||
  !env.SEED_USER_PASSWORD
) {
  throw new Error(
    'Verifica NODE_ENV y SEED_USER_* en backend/.env de desarrollo.',
  );
}

const dir = mkdtempSync(join(tmpdir(), 'eventgo-integration-'));
const config = join(dir, 'demo.json');
try {
  writeFileSync(
    config,
    JSON.stringify({
      DEMO_EMAIL: env.SEED_USER_EMAIL,
      DEMO_PASSWORD: env.SEED_USER_PASSWORD,
    }),
    { flag: 'wx', mode: 0o600 },
  );
  const result = spawnSync(
    'flutter',
    [
      'test',
      'integration_test/eventgo_test.dart',
      '--dart-define-from-file=' + config,
      ...process.argv.slice(2),
    ],
    { cwd: join(root, 'mobile'), stdio: 'inherit' },
  );
  if (result.error) throw result.error;
  process.exitCode = result.status ?? 1;
} finally {
  rmSync(config, { force: true });
  rmdirSync(dir);
}
