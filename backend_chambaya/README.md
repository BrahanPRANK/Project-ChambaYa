# Backend ChambaYa

Backend API de ChambaYa construido con Node.js, Express, Prisma, PostgreSQL y Socket.IO.

## Contenido

```txt
backend_chambaya/
  src/                 Codigo fuente de la API
  prisma/              Schema, migraciones y seeders
  docs/                Documentacion de API, servicios externos y credenciales demo
  docker-compose.yml   PostgreSQL local para desarrollo
  package.json         Scripts y dependencias del backend
```

## Requisitos

- Node.js 20 recomendado, 18 como minimo.
- npm.
- Docker Desktop.
- PostgreSQL local mediante Docker Compose.
- Claves externas si se prueban Google, Facebook, Stripe, Resend o Cloudinary.

## Instalacion

```bash
cd backend_chambaya
npm install
copy .env.example .env
```

En macOS o Linux:

```bash
cp .env.example .env
```

Edita `.env` con tus credenciales reales. Para desarrollo local se usa:

```txt
DATABASE_URL="postgresql://postgres:postgres@localhost:5433/chambaya?schema=public"
PORT=4000
APP_URL="http://localhost:4000"
FRONTEND_URL="http://localhost:5173"
```

## Base de datos

Levantar PostgreSQL:

```bash
docker compose up -d
```

Aplicar Prisma:

```bash
npx prisma generate
npx prisma migrate dev
npm run seed
```

Abrir Prisma Studio:

```bash
npm run prisma:studio
```

Reset local completo:

```bash
docker compose down -v
docker compose up -d
npx prisma migrate dev
npm run seed
```

Seed demo destructivo:

```bash
npm run db:demo
```

## Ejecutar API

```bash
npm run dev
```

La API queda en:

```txt
http://localhost:4000/api
```

Health check:

```txt
GET http://localhost:4000/api/health
```

## Scripts

```bash
npm run dev
npm start
npm run prisma:generate
npm run prisma:migrate
npm run prisma:validate
npm run seed
npm run db:demo
npm run jobs:expire-premium
```

## Documentacion

```txt
docs/consumoApi.md
docs/configuracion_servicios_externos.md
docs/credenciales_demo.md
docs/useradmin.md
docs/transferirS3.md
docs/postman_collection.json
```

## Modulos principales

- `auth`: registro, login, Google, Facebook, refresh token, recuperacion y verificacion de correo.
- `users`: perfil, proveedores, profesiones, distrito y foto.
- `workPosts`: publicaciones de trabajos creadas por clientes.
- `providerPosts`: publicaciones de trabajos realizados por proveedores.
- `applications`: postulaciones de proveedores a trabajos.
- `conversations`: chat, mensajes, imagenes, vistos, mute y archive.
- `deals`: acuerdos, aceptacion, finalizacion y cancelacion.
- `reviews`: calificaciones despues de finalizar trabajos.
- `notifications`: notificaciones internas y eventos para la app.
- `uploads`: subida de imagenes hacia Cloudinary.
- `premium`: checkout, pagos y activacion premium.
- `verifications`: verificacion con DNI, liveness y revision admin.
- `admin`: panel administrativo, reportes y moderacion.

## Notas para clientes

La app Flutter y la web no consumen archivos internos del backend. Solo llaman a la API HTTP en `http://localhost:4000/api` o a la IP local de la PC cuando se prueba desde celular fisico.
