# Usuario administrador

El seed crea automaticamente un administrador si estas variables existen en `.env`:

```env
ADMIN_EMAIL="admin@chambaya.local"
ADMIN_PASSWORD="admin123456"
ADMIN_NAME="Admin ChambaYa"
```

Credenciales locales actuales:

```txt
Correo: admin@chambaya.local
Password: admin123456
```

## Crear o recrear el admin por seed

```bash
npm run seed
```

## Crear admin manualmente por API

1. Registra o identifica el usuario que sera admin.
2. Inicia sesion con un admin existente y copia el `accessToken`.
3. En Postman:

```txt
POST http://localhost:4000/api/admin/admins
Authorization: Bearer ACCESS_TOKEN_ADMIN
Content-Type: application/json
```

Body:

```json
{
  "userId": "UUID_DEL_USUARIO",
  "role": "ADMIN"
}
```

## Ver solicitudes de verificacion

```txt
GET http://localhost:4000/api/verifications/admin/pending
Authorization: Bearer ACCESS_TOKEN_ADMIN
```

## Aprobar o rechazar verificacion

```txt
PATCH http://localhost:4000/api/verifications/admin/ID_SOLICITUD/review
Authorization: Bearer ACCESS_TOKEN_ADMIN
Content-Type: application/json
```

Body:

```json
{
  "status": "APPROVED",
  "note": "Documento visual revisado"
}
```
