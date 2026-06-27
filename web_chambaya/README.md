# ChambaYa Web

Cliente web hecho con Next.js y Tailwind. Usa la API ubicada en `../backend_chambaya` y corre en el puerto `5173` para coincidir con el CORS local.

## Instalar

```bash
cd web_chambaya
npm install
copy .env.example .env.local
```

En macOS/Linux:

```bash
cp .env.example .env.local
```

Configura:

```txt
NEXT_PUBLIC_API_BASE_URL=http://localhost:4000/api
NEXT_PUBLIC_GOOGLE_CLIENT_ID=TU_WEB_CLIENT_ID_DE_GOOGLE
```

## Ejecutar

Primero levanta el backend:

```bash
cd ../backend_chambaya
docker compose up -d
npm run dev
```

Luego inicia la web:

```bash
npm run dev
```

Abrir:

```txt
http://localhost:5173
```

## Google Auth web

Crea un OAuth Client ID tipo `Web application` en Google Cloud y agrega:

```txt
Authorized JavaScript origins:
http://localhost:5173
```

Usa ese client id en `NEXT_PUBLIC_GOOGLE_CLIENT_ID`. El backend tambien debe tener un `GOOGLE_CLIENT_ID` que acepte el `idToken` enviado desde la web.

## Alcance de esta web

- Registro normal y login normal.
- Login con Google.
- Trabajos, proveedores, busqueda, postulacion y contacto.
- Mensajes.
- Avisos internos.
- Perfil del usuario.
- Panel admin basico para usuarios, verificaciones y reportes.

Premium y la foto de verificacion para activar beneficios se mantienen solo en la app movil.
