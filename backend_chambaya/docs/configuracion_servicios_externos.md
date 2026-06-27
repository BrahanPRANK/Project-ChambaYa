# Configuracion de servicios externos

Esta guia indica que datos debes poner en `.env` y en Google Cloud para que Google Auth, Stripe, Resend y Cloudinary funcionen.

## Google Auth

En `.env`:

```env
GOOGLE_CLIENT_ID="WEB_CLIENT_ID.apps.googleusercontent.com"
```

El valor debe ser el **OAuth Client ID tipo Web application**, no el Android client id.

En Flutter tambien debe usarse ese mismo Web Client ID:

```bash
flutter run --dart-define GOOGLE_SERVER_CLIENT_ID=WEB_CLIENT_ID.apps.googleusercontent.com
```

Para Android, en Google Cloud Console tambien crea un OAuth Client ID tipo **Android** con:

```txt
Package name: com.chambaya.app
SHA-1 debug: F2:37:05:80:4A:05:FC:C3:25:A6:6C:CE:BE:8E:D1:2E:26:CF:13:72
```

Si luego generas una firma release real, crea otro OAuth Android con el SHA-1 de release.

## Stripe Premium

En `.env`:

```env
STRIPE_SECRET_KEY="sk_test_..."
STRIPE_WEBHOOK_SECRET="whsec_..."
APP_URL="http://localhost:4000"
FRONTEND_URL="http://localhost:5173"
```

Para pruebas locales, el backend ahora activa premium al volver por `/api/premium/success` verificando la sesion pagada en Stripe. Para produccion o pruebas completas con webhook, configura este endpoint:

```txt
POST http://TU_DOMINIO/api/premium/webhook
```

Eventos recomendados:

```txt
checkout.session.completed
checkout.session.expired
charge.refunded
charge.refund.updated
```

## Resend

En `.env`:

```env
RESEND_API_KEY="re_..."
RESEND_FROM_EMAIL="ChambaYa <correo@tudominio.com>"
```

En modo prueba puedes usar `onboarding@resend.dev`, pero para enviar a correos reales normalmente debes verificar un dominio en Resend.

## Cloudinary

En `.env`:

```env
CLOUDINARY_CLOUD_NAME="..."
CLOUDINARY_API_KEY="..."
CLOUDINARY_API_SECRET="..."
```

Estas credenciales se usan solo en backend. La app Flutter sube imagenes mediante `/api/uploads/...`.
