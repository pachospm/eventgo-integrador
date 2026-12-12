# EventGo

Aplicación de aula para crear una cuenta, iniciar sesión, descubrir eventos colombianos, buscar, filtrar y cerrar sesión. La API consulta PostgreSQL. El catálogo de demostración tiene 12 eventos ficticios, seis categorías, tres destacados y dos actividades gratuitas.

## Crear una cuenta

1. Abre EventGo y toca **Crear cuenta** debajo de **Iniciar sesión**. Si ya estás en Inicio, abre el menú de usuario y toca **Cerrar sesión**.
2. Escribe tu nombre y un correo que no se haya registrado en esa instalación. Para los ejercicios puedes usar una dirección ficticia como `sofia@example.test`.
3. Elige una contraseña de al menos 8 caracteres y un máximo de 72 bytes en UTF-8. Confírmala y toca **Crear cuenta**.

La aplicación abre el catálogo de inmediato. En el siguiente acceso usa el mismo correo y contraseña. La cuenta queda en la base de datos de la API que usaste. Cada instalación local tiene su propia base. El registro funciona sin enviar correos de verificación.

## Requisitos

El entorno de verificación usó Node.js 24.18.0, npm 12.2.3, Docker Engine 29.6.2, Compose 5.3.1, PostgreSQL 17, Flutter estable 3.47.4 y Dart 3.13.3. Usa Node 24 y los archivos de bloqueo incluidos para reproducir NestJS 12.5.1, TypeScript 6.0.3 y Prisma 6.19.0. Para iOS necesitas macOS con Xcode y simulador. Para Android necesitas el SDK, un JDK compatible con Gradle y un emulador o teléfono. Ejecuta `flutter doctor -v` para comprobarlos.

## Arranque desde un clon limpio

### 1. Prepara PostgreSQL desde la raíz

```sh
node scripts/configure-local.cjs
docker compose config --quiet
docker compose up -d --wait db
docker compose ps
```

El script usa `.env.example` y `backend/.env.example`. Genera contraseñas y secretos aleatorios, conserva los archivos que ya existen y nunca imprime sus valores. Los dos `.env` son privados. En una instalación previa, comprueba la configuración manualmente.

| Archivo | Valores que debes revisar |
| --- | --- |
| `.env` | `DB_NAME=eventgo`, `DB_USER=eventgo`, `DB_PORT=5434` y `DB_PASSWORD` para PostgreSQL. `API_PORT=3000` y `JWT_SECRET` para el contenedor opcional. |
| `backend/.env` | `DATABASE_URL` debe apuntar a `127.0.0.1:5434/eventgo` y usar las mismas credenciales. `NODE_ENV=development`, `PORT=3000`, `HOST=127.0.0.1`, `JWT_SECRET`, `JWT_EXPIRES_IN=15m` y `SEED_USER_*`. |

Para rotar un secreto genera uno nuevo con `openssl rand -hex 32`. Configura al menos 32 caracteres aleatorios. Una rotación invalida los JWT anteriores. Usa la contraseña normal en `DB_PASSWORD` y su versión codificada para URL en `DATABASE_URL` y, si contiene caracteres especiales, en `DB_PASSWORD_URL` de la raíz. El script crea una contraseña hexadecimal en instalaciones nuevas.

### 2. Prepara la base y ejecuta NestJS en el host

En la misma terminal, partiendo de la raíz, ejecuta lo siguiente.

```sh
cd backend
npm ci
npx prisma validate
npx prisma generate
npx prisma migrate deploy
npx prisma migrate status
npm run seed
npm run start:dev
```

Deja esa terminal abierta. En otra verifica `curl -fsS http://127.0.0.1:3000/api/v1/health`. La respuesta debe ser `{"status":"ok"}`. En desarrollo puedes consultar [Swagger](http://127.0.0.1:3000/api/v1/docs). Adapta el puerto al valor de `PORT`.

Si prefieres la cuenta de demostración, consulta `SEED_USER_EMAIL` y `SEED_USER_PASSWORD` en tu archivo privado `backend/.env`. El script genera una contraseña distinta en cada instalación nueva. Si configuraste los archivos manualmente, completa también la contraseña de la base en `DATABASE_URL`.

Para cambiarla edita `SEED_USER_EMAIL` y `SEED_USER_PASSWORD` en `backend/.env` y vuelve a ejecutar `npm run seed`. Usa un correo válido y una contraseña ficticia de al menos ocho caracteres y máximo 72 bytes. El seed solo acepta `development` o `test`. Actualiza la cuenta identificada por `demoKey` y renueva las fechas de los eventos demo a partir del día local de Bogotá, cada tres días. Las claves estables evitan duplicados. Una colisión de correo con otra cuenta cancela la transacción. No asigna identificadores de estudiantes ni escribe compras.

### 3. Ejecuta Flutter desde otra terminal

Desde la raíz selecciona el equipo con `flutter devices`. Si hay varios destinos añade `-d ID_DEL_DISPOSITIVO` al comando de ejecución.

```sh
cd mobile
flutter pub get
flutter devices
flutter run
```

En depuración el cliente elige por defecto el puerto 3000 y la dirección del simulador correspondiente. También puedes fijar la URL completa en la compilación.

| Entorno | Comando desde `mobile/` |
| --- | --- |
| Emulador Android | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1` |
| Simulador iOS | `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1` |
| Teléfono en la misma red | `flutter run --dart-define=API_BASE_URL=http://IP_LAN_DEL_HOST:3000/api/v1` |

Para un teléfono, sustituye la IP, ejecuta NestJS en el host con `HOST` igual a la IP local de la interfaz de red y permite solo el acceso local autorizado al puerto de la API. Mantén PostgreSQL en loopback. El cliente exige HTTPS fuera de debug. Android admite HTTP únicamente en la configuración de depuración. iOS conserva las restricciones de transporte del sistema. Este proyecto incluye iOS y Android.

### Alternativa con API en Docker

Tras instalar, migrar y ejecutar el seed desde `backend/`, ejecuta en la raíz `docker compose up -d --build backend`. El contenedor usa `db:5432` en la red interna y expone la API en `127.0.0.1:3000` por defecto. Funciona con `NODE_ENV=production`, sin Swagger ni carga automática del usuario demo. Esta modalidad es para uso local de aula. Un despliegue real requiere HTTPS, gestión de secretos y revisión de seguridad.

Si usas las dos modalidades a la vez, asigna `PORT=3001` en `backend/.env` para el host y conserva `API_PORT=3000` para Docker. Indica el puerto elegido a Flutter. Las claves se generan por separado, por lo que cambiar de servidor puede exigir un nuevo inicio de sesión.

## Pruebas

Desde la raíz inicia la base de pruebas en memoria. Los comandos e2e migran únicamente `eventgo_test` en `127.0.0.1:55434` y ejecutan dos veces el seed de prueba. El perfil `test` no comparte el volumen del curso.

```sh
docker compose --profile test up -d --wait test-db
cd backend
npm run build
npm run lint
npm test -- --runInBand
npm run test:e2e
cd ../mobile
flutter analyze
flutter test
cd ..
node scripts/test-mobile.cjs -d ID_DEL_SIMULADOR
```

La prueba móvil usa el servicio de desarrollo o Docker con los datos de ejemplo. Ejecútala en un simulador de prueba, pues inicia y cierra la sesión. El script lee la cuenta ficticia de `backend/.env`, entrega solo esos dos valores a la prueba en un archivo temporal y lo elimina al terminar. No compartas los ejecutables de las pruebas.

### Prueba del registro en el emulador

Con `test-db` activo y la API ya compilada, ejecuta `node test/run.cjs --serve` desde `backend/`. El servicio temporal escucha en el puerto 3012. En otra terminal, desde `mobile/`, ejecuta el siguiente comando para el simulador de iOS. Para el emulador de Android cambia `127.0.0.1` por `10.0.2.2`.

```sh
flutter test -d ID_DEL_SIMULADOR --dart-define=API_BASE_URL=http://127.0.0.1:3012/api/v1 integration_test/register_test.dart
```

La prueba crea una cuenta temporal, abre el catálogo, cierra sesión y vuelve a entrar. Al terminar, detén la API de prueba con Ctrl+C y ejecuta `docker compose --profile test stop test-db` desde la raíz.

## Problemas frecuentes

| Síntoma | Qué revisar |
| --- | --- |
| Falta `DATABASE_URL` o Prisma indica P1001 | Ejecuta la CLI desde `backend/`. Comprueba `docker compose ps`, el puerto publicado, la contraseña y el host de la URL. En el contenedor, `localhost` se refiere al propio contenedor. |
| El volumen ya tenía datos | Cambiar las variables de Compose no cambia la contraseña de un volumen inicializado. Recupera la configuración local correcta y verifica el historial con `npx prisma migrate status` antes de aplicar cambios. Conserva el volumen. |
| Puerto ocupado | Cambia `DB_PORT` y el puerto en `DATABASE_URL` juntos. Para la API usa `PORT` o `API_PORT` y ajusta `API_BASE_URL`. |
| Cliente Prisma sin generar o error de módulos | Ejecuta `npm ci` y `npx prisma generate` en `backend/` con Node 24. Usa los scripts incluidos y el cliente de `@prisma/client`. |
| Error de Compose o Dockerfile | Valida `docker compose config --quiet` en la raíz. El contexto es `backend/`. Allí deben estar Dockerfile, el lockfile y el esquema. |
| El móvil no conecta | Verifica health desde el host, el prefijo `/api/v1` y la dirección del emulador. Reinicia Flutter al cambiar `--dart-define`. Una falla de red al restaurar permite reintentar. |
| Sin eventos o HTTP 429 | Para renovar fechas ejecuta el seed local de nuevo. El inicio de sesión y el registro permiten diez intentos por IP y por minuto cada uno. |

## Alcance del curso

La interfaz funcional cubre registro, inicio de sesión y exploración de eventos. El detalle, carrito, checkout, pago, ticket QR, historial, perfil y notificaciones quedan para los estudiantes. La aplicación aún no incluye recuperación de contraseña, autenticación social, servicios de correo ni pagos reales.
