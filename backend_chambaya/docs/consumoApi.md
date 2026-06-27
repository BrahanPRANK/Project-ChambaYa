# Documentación de API — ChambaYa Backend

> Documentación para consumo del frontend Flutter.

---

## Stack

| Tecnología | Detalle |
|-----------|---------|
| **Base URL** | `http://<host>:4000/api` |
| **Framework** | Express 4.21 |
| **Auth** | JWT (Access + Refresh tokens) |
| **Tiempo real** | Socket.IO 4 |
| **Pagos** | Stripe |
| **Archivos** | Cloudinary |

---

## Formato de respuestas

### Éxito (objeto individual)
```json
{ "data": { ... } }
```

### Éxito (lista paginada)
```json
{ "data": [ ... ], "meta": { "total": number, "page": number, "limit": number } }
```

### Éxito (auth — login/register/refresh)
```json
{ "user": { ... }, "accessToken": "string", "refreshToken": "string" }
```

### Error
```json
{ "message": "string", "details": [...] | null }
```

---

## Autenticación

- **Access Token** — se envía en header `Authorization: Bearer <token>`. Expira en 15 minutos.
- **Refresh Token** — se usa en `POST /api/auth/refresh` para obtener nuevos tokens. Expira en 30 días.
- **Logout** — llama `POST /api/auth/logout` para revocar el refresh token.

---

## Endpoints

---

### 1. Health

| Método | Ruta | Auth | Descripción |
|--------|------|------|-------------|
| GET | `/api/health` | ❌ | Verificar que el servidor está activo |

**Respuesta:**
```json
{ "status": "ok", "service": "chambaya-backend", "timestamp": "2025-01-01T00:00:00.000Z" }
```

---

### 2. Auth — `/api/auth`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| POST | `/api/auth/register` | ❌ | `{ name: string (2-80), email: string, password: string (6-100) }` | `201` `{ user, accessToken, refreshToken }` |
| POST | `/api/auth/login` | ❌ | `{ email: string, password: string }` | `200` `{ user, accessToken, refreshToken }` |
| POST | `/api/auth/google` | ❌ | `{ idToken }` o `{ googleId, email, name, profilePicture? }` | `200` `{ user, accessToken, refreshToken }` |
| POST | `/api/auth/refresh` | ❌ | `{ refreshToken: string }` | `200` `{ user, accessToken, refreshToken }` |
| POST | `/api/auth/logout` | ❌ | `{ refreshToken?: string }` | `204` Sin contenido |
| GET | `/api/auth/me` | ✅ Bearer | — | `200` `{ user: {...} }` |
| POST | `/api/auth/verify-email` | ❌ | `{ token: string }` | `204` Sin contenido |
| POST | `/api/auth/resend-verification` | ✅ Bearer | — | `204` Sin contenido |
| POST | `/api/auth/forgot-password` | ❌ | `{ email: string }` | `204` Sin contenido |
| POST | `/api/auth/reset-password` | ❌ | `{ token: string, password: string }` | `204` Sin contenido |
| POST | `/api/auth/change-password` | ✅ Bearer | `{ currentPassword: string, newPassword: string }` | `204` Sin contenido |

---

### 3. Users — `/api/users`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| GET | `/api/users/me` | ✅ Bearer | — | `200` `{ data: user }` (con distrito y profesiones) |
| PATCH | `/api/users/me` | ✅ Bearer | `{ name?, profilePicture?, description?, yearsExperience?, districtId?, mainProfessionId?, secondaryProfessionIds?, availability? }` | `200` `{ data: user }` |
| GET | `/api/users/providers` | ❌ | `?page=&limit=&search=&districtId=&professionId=` | `200` `{ data: [...], meta: {...} }` |
| GET | `/api/users/providers/:id` | ❌ | — | `200` `{ data: providerWithPostsAndReviews }` |

---

### 4. Catalog — `/api/catalog`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| GET | `/api/catalog/districts` | ❌ | — | `200` `{ data: [District] }` |
| POST | `/api/catalog/districts` | ✅ ADMIN | `{ name, province?, region?, isActive? }` | `201` `{ data: District }` |
| GET | `/api/catalog/professions` | ❌ | `?search=` | `200` `{ data: [Profession] }` |
| POST | `/api/catalog/professions` | ✅ ADMIN | `{ name, slug?, isActive? }` | `201` `{ data: Profession }` |

---

### 5. Work Posts — `/api/work-posts`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| GET | `/api/work-posts` | ❌ | `?search=&districtId=&professionId=&status=ACTIVE&page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| GET | `/api/work-posts/:id` | ❌ | — | `200` `{ data: workPostWithApplications }` |
| POST | `/api/work-posts` | ✅ Bearer | `{ title, description, budget?, urgency, districtId?, professionIds: [...], images?: [...] }` | `201` `{ data: workPost }` |
| PATCH | `/api/work-posts/:id` | ✅ Bearer (owner) | `{ title?, description?, budget?, urgency?, districtId? }` | `200` `{ data: workPost }` |
| POST | `/api/work-posts/:id/close` | ✅ Bearer (owner) | — | `200` `{ data: workPost }` |
| DELETE | `/api/work-posts/:id` | ✅ Bearer (owner) | — | `204` Sin contenido |

> **Notas:**
> - `urgency`: `"LOW"` | `"MEDIUM"` | `"HIGH"`
> - `status`: `"ACTIVE"` | `"CLOSED"` | `"DELETED"`
> - Al crear se notifica a proveedores con profesiones + distrito coincidentes.

---

### 6. Provider Posts — `/api/provider-posts`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| GET | `/api/provider-posts/provider/:providerId` | ❌ | `?page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| POST | `/api/provider-posts` | ✅ Bearer (provider) | `{ description?, images?: [...] }` | `201` `{ data: providerPost }` |
| PATCH | `/api/provider-posts/:id` | ✅ Bearer (owner) | `{ description? }` | `200` `{ data: providerPost }` |
| DELETE | `/api/provider-posts/:id` | ✅ Bearer (owner) | — | `204` Sin contenido |
| POST | `/api/provider-posts/:id/like` | ✅ Bearer | — | `200/201` toggle |
| POST | `/api/provider-posts/:id/comments` | ✅ Bearer | `{ content: string }` | `201` `{ data: comment }` |
| DELETE | `/api/provider-posts/comments/:commentId` | ✅ Bearer | — | `204` Sin contenido |

---

### 7. Applications — `/api/applications`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| POST | `/api/applications/work-posts/:workPostId` | ✅ Bearer (provider) | — | `201` `{ data: application }` |
| GET | `/api/applications/me` | ✅ Bearer | — | `200` `{ data: [applications] }` |
| PATCH | `/api/applications/:id/status` | ✅ Bearer | `{ status: "ACCEPTED" \| "REJECTED" \| "CANCELLED" }` | `200` `{ data: application }` |

---

### 8. Conversations — `/api/conversations`

> **Todas requieren Bearer.**

| Método | Ruta | Body / Query | Respuesta |
|--------|------|-------------|-----------|
| GET | `/api/conversations` | — | `200` `{ data: [conversations] }` |
| POST | `/api/conversations/direct` | `{ userId: uuid }` | `201` `{ data: conversation }` |
| POST | `/api/conversations/application` | `{ applicationId: uuid }` | `201` `{ data: conversation }` |
| GET | `/api/conversations/:id/messages` | `?page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| POST | `/api/conversations/:id/messages` | `{ content?, imageUrl?, cloudinaryPublicId?, type? }` | `201` `{ data: message }` |
| PATCH | `/api/conversations/:id/mute` | `{ muted: boolean }` | `200` `{ data: { muted } }` |
| PATCH | `/api/conversations/:id/archive` | `{ archived: boolean }` | `200` `{ data: { archived } }` |
| PATCH | `/api/conversations/:id/messages/:messageId` | `{ content: string }` | `200` `{ data: message }` |
| DELETE | `/api/conversations/:id/messages/:messageId` | — | `204` Sin contenido |

> **Notas:**
> - `listMessages` ahora marca `seenAt` en mensajes no vistos y emite `messages:seen` por socket.

---

### 9. Deals — `/api/deals`

> **Todas requieren Bearer.**

| Método | Ruta | Body | Respuesta |
|--------|------|------|-----------|
| GET | `/api/deals` | — | `200` `{ data: [deals] }` |
| POST | `/api/deals` | `{ conversationId, clientId, providerId, workPostId?, applicationId? }` | `201` `{ data: deal }` |
| POST | `/api/deals/:id/accept` | — | `200` `{ data: deal }` |
| POST | `/api/deals/:id/finish` | — | `200` `{ data: deal }` |
| POST | `/api/deals/:id/cancel` | — | `200` `{ data: deal }` |

> **Notas:**
> - Al aceptar/envía notificación `DEAL_ACCEPTED`.
> - Al completar notifica `DEAL_FINISHED` e incrementa `completedDeals` de ambos usuarios.
> - Al cancelar notifica a la otra parte.

---

### 10. Reviews — `/api/reviews`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| GET | `/api/reviews/user/:userId` | ❌ | `?page=&limit=` | `200` `{ data: [reviews], meta: {...} }` |
| POST | `/api/reviews` | ✅ Bearer | `{ dealId, rating: 1-5, comment? }` | `201` `{ data: review }` |

---

### 11. Notifications — `/api/notifications`

> **Todas requieren Bearer.**

| Método | Ruta | Body / Query | Respuesta |
|--------|------|-------------|-----------|
| GET | `/api/notifications` | `?page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| POST | `/api/notifications/devices` | `{ token: string, platform: "ANDROID"\|"IOS"\|"WEB" }` | `201` `{ data: deviceToken }` |
| PATCH | `/api/notifications/:id/read` | — | `200` `{ data: notification }` |
| PATCH | `/api/notifications/read-all` | — | `204` Sin contenido |

---

### 12. Reports — `/api/reports`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| POST | `/api/reports` | ✅ Bearer | `{ reportedUserId?, targetType, targetId, reason, description? }` | `201` `{ data: report }` |
| GET | `/api/reports` | ✅ ADMIN/MOD | `?status=&page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| PATCH | `/api/reports/:id/review` | ✅ ADMIN/MOD | `{ status }` | `200` `{ data: report }` |

---

### 13. Premium — `/api/premium`

| Método | Ruta | Auth | Body / Query | Respuesta |
|--------|------|------|-------------|-----------|
| GET | `/api/premium/success` | ❌ | `?session_id=` | Redirección |
| GET | `/api/premium/cancel` | ❌ | — | Redirección |
| GET | `/api/premium/me` | ✅ Bearer | — | `200` `{ data: { isPremium, premiumExpiresAt, history } }` |
| POST | `/api/premium/checkout` | ✅ Bearer (provider) | `{ amount?, currency? }` | `201` `{ data: { payment, checkoutUrl, checkoutSessionId } }` |
| POST | `/api/premium/payments` | ✅ Bearer (provider) | `{ amount?, currency? }` | `201` (alias) |
| POST | `/api/premium/activate` | ✅ ADMIN | `{ userId, paymentId? }` | `201` `{ data: premiumEntitlement }` |
| POST | `/api/premium/webhook` | ❌ | Raw Stripe event | `200` `{ received: true }` |

> **Notas:**
> - Webhook maneja `checkout.session.completed`, `checkout.session.expired` (→ FAILED), `charge.refunded` (→ REFUNDED).
> - `success_url` ahora apunta al backend, que redirige al frontend.
> - Scheduler automático (02:00 daily) expira premium vencidos.

---

### 14. Admin — `/api/admin`

> **Todas requieren Bearer + ADMIN.**

| Método | Ruta | Body / Query | Respuesta |
|--------|------|-------------|-----------|
| POST | `/api/admin/admins` | `{ userId, role? }` | `201` `{ data: admin }` |
| GET | `/api/admin/users` | `?search=&page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| PATCH | `/api/admin/users/:id/active` | `{ isActive: boolean }` | `200` `{ data: user }` |
| GET | `/api/admin/audit-logs` | `?page=&limit=` | `200` `{ data: [...], meta: {...} }` |
| PATCH | `/api/admin/reviews/:id/status` | `{ status: "ACTIVE"\|"HIDDEN"\|"DELETED" }` | `200` `{ data: review }` |

---

### 15. Uploads — `/api/uploads`

> **Todas requieren Bearer.** Multipart, campo `image`, máx 5MB.

| Método | Ruta | Respuesta |
|--------|------|-----------|
| POST | `/api/uploads/profile` | `201` `{ data: { imageUrl, cloudinaryPublicId, ... } }` |
| POST | `/api/uploads/work-posts` | Igual |
| POST | `/api/uploads/provider-posts` | Igual |
| POST | `/api/uploads/messages` | Igual |

---

## Socket.IO

### Eventos del servidor al cliente

| Evento | Payload | Descripción |
|--------|---------|-------------|
| `notification:new` | `{ id, type, title, body, ... }` | Nueva notificación |
| `message:new` | `{ id, conversationId, senderId, content, ... }` | Nuevo mensaje |
| `message:updated` | `{ id, conversationId, content, ... }` | Mensaje editado |
| `message:deleted` | `{ id, conversationId }` | Mensaje eliminado |
| `messages:seen` | `{ conversationId, userId, seenAt }` | Mensajes vistos |
| `presence:update` | `{ userId, isOnline }` | Usuario conectado/desconectado |
| `typing:start` | `{ conversationId, userId }` | Escribiendo |
| `typing:stop` | `{ conversationId, userId }` | Dejó de escribir |

### Eventos del cliente al servidor

| Evento | Payload |
|--------|---------|
| `conversation:join` | `conversationId: string` |
| `conversation:leave` | `conversationId: string` |
| `typing:start` | `conversationId: string` |
| `typing:stop` | `conversationId: string` |

---

## Variables de entorno (backend)

```
DATABASE_URL           postgresql://user:pass@localhost:5433/chambaya
PORT                   4000
JWT_ACCESS_SECRET      <secret>
JWT_REFRESH_SECRET     <secret>
APP_URL                http://localhost:4000
FRONTEND_URL           http://localhost:5173
GOOGLE_CLIENT_ID       <google-client-id>
STRIPE_SECRET_KEY      <stripe-secret>
STRIPE_WEBHOOK_SECRET  <webhook-secret>
RESEND_API_KEY         <resend-api-key>
CLOUDINARY_CLOUD_NAME  <cloud-name>
CLOUDINARY_API_KEY     <cloud-api-key>
CLOUDINARY_API_SECRET  <cloud-api-secret>
```

---

> Documentación actualizada — ChambaYa.
