export function validateEnvironment(env: Record<string, unknown>) {
  const { DATABASE_URL, JWT_SECRET, JWT_EXPIRES_IN = '15m' } = env;
  const port = Number(env.PORT ?? 3000);
  if (
    typeof DATABASE_URL !== 'string' ||
    !URL.canParse(DATABASE_URL) ||
    !['postgresql:', 'postgres:'].includes(new URL(DATABASE_URL).protocol)
  ) {
    throw new Error('Configura DATABASE_URL para PostgreSQL.');
  }
  if (
    typeof JWT_SECRET !== 'string' ||
    JWT_SECRET.trim().length < 32 ||
    /REEMPLAZAR|CHANGE_ME|CAMBIAR/i.test(JWT_SECRET)
  ) {
    throw new Error('Genera un JWT_SECRET local con openssl rand -hex 32.');
  }
  const match = /^(\d{1,6})([smh])$/.exec(String(JWT_EXPIRES_IN));
  const seconds =
    match &&
    Number(match[1]) * (match[2] === 'h' ? 3600 : match[2] === 'm' ? 60 : 1);
  if (!seconds || seconds > 86400)
    throw new Error('JWT_EXPIRES_IN debe estar entre 1s y 24h.');
  if (!Number.isInteger(port) || port < 1 || port > 65535)
    throw new Error('PORT inválido.');
  return { ...env, PORT: port, JWT_SECONDS: seconds };
}
