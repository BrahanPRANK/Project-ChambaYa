# ChambaYa Flutter

Aplicacion movil de ChambaYa desarrollada con Flutter y Dart.

## Requisitos

- Flutter SDK instalado.
- Android Studio o emulador configurado.
- Backend activo desde `../backend_chambaya`.

## Instalar dependencias

```bash
cd app_chambaya
flutter pub get
```

## Ejecutar

Primero levanta la API:

```bash
cd ../backend_chambaya
docker compose up -d
npm run dev
```

Luego ejecuta Flutter:

```bash
cd ../app_chambaya
flutter run
```

Para emulador Android:

```bash
flutter run --dart-define API_BASE_URL=http://10.0.2.2:4000/api
```

Para celular fisico en la misma red Wi-Fi:

```bash
flutter run --dart-define API_BASE_URL=http://TU_IP_LOCAL:4000/api
```

## Validar

```bash
flutter analyze
flutter build apk --debug
```

## Funcionalidades principales

- Registro e inicio de sesion.
- Login con Google y Facebook.
- Pantalla de trabajos y publicacion de solicitudes.
- Busqueda de proveedores.
- Chat con mensajes en tiempo real.
- Subida de imagenes para perfil, trabajos, mensajes y reportes.
- Perfil de usuario y perfil publico.
- Premium y verificacion con camara, sonrisa y DNI.
- Notificaciones locales conectadas a eventos del backend.

## Configuracion de API

La URL base se define en:

```txt
lib/core/config/app_config.dart
```

En desarrollo se recomienda pasar `API_BASE_URL` por `--dart-define` para no depender de una IP fija.

## Signing report Android

```bash
cd android
.\gradlew signingReport
```
