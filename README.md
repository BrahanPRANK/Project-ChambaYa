# ChambaYa Backend

Backend Node.js + Express + Prisma + PostgreSQL para ChambaYa.

## Requisitos

- Node.js 18+
- PostgreSQL

## Inicio rapido

```bash
npm install
copy .env.example .env
docker compose up -d
npx prisma generate
npx prisma migrate dev --name init
npm run seed
npm run dev
```

La API queda en:

```txt
http://localhost:4000/api
```

Health check:

```txt
GET /api/health
```

## PostgreSQL con Docker

El proyecto incluye `docker-compose.yml` con PostgreSQL 16 y un volumen persistente:

```bash
docker compose up -d
```

La base queda disponible en:

```txt
postgresql://postgres:postgres@localhost:5433/chambaya?schema=public
```

Para detener el contenedor sin borrar datos:

```bash
docker compose down
```

Para borrar la base local completa, incluyendo el volumen:

```bash
docker compose down -v
```

## Modulos incluidos

- Auth normal y Google
- Usuarios y proveedores
- Distritos y oficios
- Publicaciones de trabajo
- Postulaciones
- Publicaciones de proveedores
- Likes y comentarios simples
- Conversaciones y mensajes
- Socket.IO para chat/presencia
- Tratos bilaterales
- Resenas bilaterales
- Notificaciones internas y tokens push
- Premium manual y pagos base
- Reportes y moderacion
- Admin y auditoria
