# ChambaYa

ChambaYa es un proyecto de servicios locales para conectar clientes y trabajadores. La raiz del repositorio ahora queda organizada por aplicaciones, separando el backend de las interfaces cliente.

## Estructura

```txt
ChambaYa/
  backend_chambaya/   API Node.js, Express, Prisma, PostgreSQL y Socket.IO
  app_chambaya/       Aplicacion movil Flutter
  web_chambaya/       Aplicacion web Next.js
  docs/               Informes, guias generales y materiales de entrega
```

## Backend

El backend fue movido a:

```txt
backend_chambaya
```

Comandos principales:

```bash
cd backend_chambaya
npm install
copy .env.example .env
docker compose up -d
npx prisma generate
npx prisma migrate dev
npm run seed
npm run dev
```

La API queda disponible en:

```txt
http://localhost:4000/api
```

Health check:

```txt
GET http://localhost:4000/api/health
```

Documentacion del backend:

```txt
backend_chambaya/README.md
backend_chambaya/docs/consumoApi.md
backend_chambaya/docs/configuracion_servicios_externos.md
backend_chambaya/docs/credenciales_demo.md
backend_chambaya/docs/useradmin.md
backend_chambaya/docs/postman_collection.json
```

## Flutter

La app movil esta en:

```txt
app_chambaya
```

Comandos principales:

```bash
cd app_chambaya
flutter pub get
flutter analyze
flutter run
```

Para emulador Android se puede apuntar al backend local con:

```bash
flutter run --dart-define API_BASE_URL=http://10.0.2.2:4000/api
```

Para celular fisico, usa la IP local de la PC en la misma red Wi-Fi:

```bash
flutter run --dart-define API_BASE_URL=http://TU_IP_LOCAL:4000/api
```

## Web

La app web esta en:

```txt
web_chambaya
```

Comandos principales:

```bash
cd web_chambaya
npm install
copy .env.example .env.local
npm run dev
```

Configura `NEXT_PUBLIC_API_BASE_URL` apuntando a:

```txt
http://localhost:4000/api
```

## Documentos de entrega

Los informes y materiales academicos generales se conservan en:

```txt
docs/
```

El informe de Flutter generado para el curso de multiplataforma esta en:

```txt
docs/Informe_ChambaYa_Multiplataforma_Flutter.docx
```

## Verificacion rapida

Backend:

```bash
cd backend_chambaya
npm run prisma:validate
node -e "require('./src/app'); console.log('backend ok')"
```

Flutter:

```bash
cd app_chambaya
flutter analyze
```

Web:

```bash
cd web_chambaya
npm run build
```
