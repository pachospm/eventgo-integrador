# API de EventGo

NestJS 12, Prisma 6 y PostgreSQL 17. Sigue el [arranque desde la raíz](../README.md) para preparar las variables, el contenedor y las migraciones.

Desde esta carpeta usa `npm run start:dev` para trabajar, `npm run build` y `npm run start:prod` para ejecutar la compilación. El proceso lee `backend/.env`.

## Cuentas

`POST /api/v1/auth/register` recibe `name` (2 a 80 caracteres), `email` y `password` (al menos 8 caracteres y máximo 72 bytes en UTF-8). El servidor normaliza el nombre y el correo, y guarda el hash de la contraseña con bcrypt. La confirmación de contraseña se compara en Flutter.

Si se crea la cuenta, la API devuelve HTTP 201 con `accessToken`, `tokenType`, `expiresIn` y `user` (id, nombre y correo). Los datos inválidos generan HTTP 400 y un correo repetido genera HTTP 409. El registro y el acceso tienen límites independientes de diez intentos por minuto e IP.

`POST /api/v1/auth/login` recibe `email` y `password` y entrega la misma estructura de sesión con HTTP 200. Usa el token Bearer en `GET /api/v1/auth/me` para consultar la cuenta activa.
