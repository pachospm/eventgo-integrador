// Crea la configuración para un clon limpio, sin reemplazar archivos locales.
const { randomBytes } = require('node:crypto');
const { existsSync, readFileSync, writeFileSync } = require('node:fs');
const { join } = require('node:path');
const { parseEnv } = require('node:util');

const root = join(__dirname, '..');
const random = () => randomBytes(32).toString('hex');
const read = (file) => readFileSync(join(root, file), 'utf8');
function create(file, content) {
  writeFileSync(join(root, file), content, { flag: 'wx', mode: 0o600 });
  console.log('Creado', file);
}

if (!existsSync(join(root, '.env'))) {
  create(
    '.env',
    read('.env.example')
      .replace('CAMBIAR_EN_CADA_EQUIPO', random())
      .replace('JWT_SECRET=', 'JWT_SECRET=' + random()),
  );
}

if (!existsSync(join(root, 'backend/.env'))) {
  const env = parseEnv(read('.env'));
  if (!env.DB_PASSWORD || env.DB_PASSWORD === 'CAMBIAR_EN_CADA_EQUIPO') {
    throw new Error(
      'Configura DB_PASSWORD en el .env de la raíz y vuelve a ejecutar este script.',
    );
  }
  const url = new URL(parseEnv(read('backend/.env.example')).DATABASE_URL);
  url.username = env.DB_USER || 'eventgo';
  url.password = encodeURIComponent(env.DB_PASSWORD);
  url.port = env.DB_PORT || '5434';
  url.pathname = '/' + (env.DB_NAME || 'eventgo');
  create(
    'backend/.env',
    read('backend/.env.example')
      .replace(/^DATABASE_URL=.*$/m, () => 'DATABASE_URL=' + url.href)
      .replace(
        /^SEED_USER_PASSWORD=$/m,
        'SEED_USER_PASSWORD=' + randomBytes(10).toString('hex'),
      )
      .replace('JWT_SECRET=', 'JWT_SECRET=' + random()),
  );
}
console.log('Se conservaron los archivos de entorno que ya existían.');
