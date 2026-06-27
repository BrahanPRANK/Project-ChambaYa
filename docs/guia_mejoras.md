# Guia de mejoras - ChambaYa

Este documento resume mejoras aplicadas y deja los comandos actualizados despues de separar el backend en `backend_chambaya`.

## Mejoras en la app Flutter

### 1. Pantalla de trabajos

- Barra de busqueda para filtrar trabajos por texto.
- Filtros por profesion y distrito.
- Foto del cliente en las tarjetas.
- Recarga con pull-to-refresh.

### 2. Detalle del trabajo

- Informacion completa del trabajo, cliente, presupuesto y urgencia.
- Acciones para postular o contactar al usuario.
- Navegacion hacia chat y perfil publico.

### 3. Pantalla de proveedores

- Listado de proveedores con foto, oficio, distrito y reputacion.
- Filtros conectados a catalogos de la API.
- Acceso al detalle publico del proveedor.

### 4. Mensajes

- Conversaciones cargadas desde la API.
- Mensajes en tiempo real con Socket.IO.
- Envio de imagenes mediante upload multipart.
- Acciones para tratos, finalizacion y reseñas.

### 5. Perfil

- Edicion de datos personales y profesionales.
- Carga de foto de perfil.
- Gestion de premium y verificacion.
- Acceso a publicaciones propias y configuracion de sesion.

### 6. Verificacion premium

- Deteccion de rostro con camara.
- Confirmacion de sonrisa antes de continuar.
- Ingreso de DNI y carga de documento.
- Envio de evidencias para revision administrativa.

## Mejoras en el backend

La documentacion detallada de endpoints esta en:

```txt
backend_chambaya/docs/consumoApi.md
```

Resumen:

- Autenticacion con access token y refresh token.
- Login normal, Google y Facebook.
- Subida de imagenes con Cloudinary.
- Notificaciones internas y eventos Socket.IO.
- Mensajes vistos, editados y eliminados.
- Tratos desde chat con aceptacion, finalizacion y reseñas.
- Premium con Stripe y expiracion programada.
- Verificacion con DNI, liveness y revision admin.
- Panel admin para reportes, usuarios, publicaciones y verificaciones.

## Como probar

Backend:

```bash
cd backend_chambaya
docker compose up -d
npm install
npx prisma generate
npx prisma migrate dev
npm run seed
npm run dev
```

Flutter:

```bash
cd app_chambaya
flutter pub get
flutter analyze
flutter run --dart-define API_BASE_URL=http://10.0.2.2:4000/api
```

Web:

```bash
cd web_chambaya
npm install
npm run dev
```

## Pruebas recomendadas

1. Registrar dos usuarios y completar perfiles.
2. Publicar un trabajo desde la app Flutter.
3. Buscar proveedores y abrir un perfil publico.
4. Enviar mensajes entre dos cuentas.
5. Crear y aceptar un trato desde el chat.
6. Finalizar el trato y registrar una reseña.
7. Probar carga de imagenes en perfil, trabajos y mensajes.
8. Ejecutar verificacion premium con rostro, sonrisa y DNI.
9. Revisar la solicitud desde una cuenta administradora.
