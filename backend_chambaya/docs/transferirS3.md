# Migración de Cloudinary a AWS S3

Guía para reemplazar completamente Cloudinary por Amazon S3 en ChambaYa.

---

## 1. Introducción

Actualmente el proyecto usa Cloudinary para almacenar y servir imágenes (perfiles, trabajos, mensajes, reportes, verificaciones). Esta guía describe cómo migrar a **Amazon S3** como reemplazo total, eliminando Cloudinary del código y las dependencias.

**¿Qué se pierde con S3?**
- Transformaciones automáticas (`quality: auto`, `fetch_format: auto`)
- CDN global integrado
- Optimización automática de imágenes

**Alternativas para cubrir eso con S3:**
- Preprocesar imágenes con **Sharp** en el servidor antes de subir
- Agregar **CloudFront** como CDN delante de S3
- Usar **Lambda@Edge** para transformaciones on-the-fly

---

## 2. Prerrequisitos

- Cuenta de AWS con acceso administrativo
- Node.js 18+
- Proyecto ChambaYa funcionando localmente
- AWS CLI instalado (opcional, para pruebas)

---

## 3. Configuración de AWS S3

### 3.1. Crear el bucket S3

1. Ir a [S3 Console](https://s3.console.aws.amazon.com/)
2. Crear un bucket:
   - **Nombre:** `chambaya-uploads` (o el que prefieras, debe ser único global)
   - **Región:** `us-east-1` o la más cercana a tus usuarios
   - **Bloquear acceso público:** Desmarcar (las imágenes se sirven públicamente)
   - **ACL:** Habilitar
   - **Versioning:** Deshabilitado
3. Una vez creado, ir a la pestaña **Permisos**

### 3.2. Configurar CORS en el bucket

Agregar esta política en **Permisos → CORS**:

```json
[
  {
    "AllowedOrigins": ["http://localhost:4000", "http://localhost:5173", "https://tudominio.com"],
    "AllowedMethods": ["GET", "PUT", "POST", "DELETE"],
    "AllowedHeaders": ["*"],
    "ExposeHeaders": ["ETag"]
  }
]
```

### 3.3. Política de bucket (acceso público de lectura)

En **Permisos → Política de bucket**:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": "*",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::chambaya-uploads/*"
    }
  ]
}
```

> **Nota:** Si prefieres no exponer el bucket públicamente, puedes generar **presigned URLs** para cada descarga. Esta guía asume acceso público para simplificar.

### 3.4. Crear usuario IAM

1. Ir a [IAM Console](https://console.aws.amazon.com/iam/)
2. **Usuarios → Crear usuario**
   - **Nombre:** `chambaya-s3`
3. **Permisos:**
   - No asignar políticas directamente
4. Crear y luego entrar al usuario
5. **Agregar permisos → Crear política inline**

Política inline (JSON):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:PutObject",
        "s3:GetObject",
        "s3:DeleteObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::chambaya-uploads",
        "arn:aws:s3:::chambaya-uploads/*"
      ]
    }
  ]
}
```

6. Ir a **Credenciales de seguridad** y **Crear clave de acceso**
   - Caso de uso: Aplicación que se ejecuta fuera de AWS
   - Guardar **Access Key ID** y **Secret Access Key**

---

## 4. Variables de Entorno

### Reemplazar en `.env`:

```diff
-# Cloudinary
-CLOUDINARY_CLOUD_NAME=tu_cloud
-CLOUDINARY_API_KEY=tu_key
-CLOUDINARY_API_SECRET=tu_secret
+# AWS S3
+AWS_REGION=us-east-1
+AWS_BUCKET_NAME=chambaya-uploads
+AWS_ACCESS_KEY_ID=AKIAxxxxxxxxxxxx
+AWS_SECRET_ACCESS_KEY=xxxxxxxxxxxxxxxxxxxxxxxxxx
```

### Actualizar `src/config/env.js`:

```diff
 module.exports = {
   // ... resto de vars ...
-  cloudinaryCloudName: process.env.CLOUDINARY_CLOUD_NAME,
-  cloudinaryApiKey: process.env.CLOUDINARY_API_KEY,
-  cloudinaryApiSecret: process.env.CLOUDINARY_API_SECRET,
+  awsRegion: process.env.AWS_REGION,
+  awsBucketName: process.env.AWS_BUCKET_NAME,
+  awsAccessKeyId: process.env.AWS_ACCESS_KEY_ID,
+  awsSecretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
 };
```

---

## 5. Dependencias

### Agregar:

```bash
npm install @aws-sdk/client-s3 @aws-sdk/lib-storage multer-s3
```

### Eliminar:

```bash
npm uninstall cloudinary multer-storage-cloudinary
```

---

## 6. Archivos a crear

### `src/services/s3.service.js`

```javascript
const { S3Client, DeleteObjectCommand } = require("@aws-sdk/client-s3");
const { Upload } = require("@aws-sdk/lib-storage");
const multer = require("multer");
const multerS3 = require("multer-s3");
const path = require("path");
const env = require("../config/env");
const ApiError = require("../utils/ApiError");
const crypto = require("crypto");

const s3Client = new S3Client({
  region: env.awsRegion,
  credentials: {
    accessKeyId: env.awsAccessKeyId,
    secretAccessKey: env.awsSecretAccessKey,
  },
});

const createUploader = (folder) => {
  return multer({
    storage: multerS3({
      s3: s3Client,
      bucket: env.awsBucketName,
      contentType: multerS3.AUTO_CONTENT_TYPE,
      key: (req, file, cb) => {
        const ext = path.extname(file.originalname).toLowerCase();
        const name = crypto.randomUUID();
        cb(null, `chambaya/${folder}/${name}${ext}`);
      },
    }),
    limits: { fileSize: 5 * 1024 * 1024 },
    fileFilter: (req, file, cb) => {
      const extension = path.extname(file.originalname || "").toLowerCase().replace(".", "");
      const allowedExtensions = ["jpg", "jpeg", "png", "webp"];
      const hasImageMime = file.mimetype?.startsWith("image/");
      const hasAllowedExtension = allowedExtensions.includes(extension);

      if (!hasImageMime && !hasAllowedExtension) {
        return cb(new ApiError(400, "Only image uploads are allowed"));
      }

      return cb(null, true);
    },
  });
};

const uploadSingleImage = (folder, fieldName = "image") => (req, res, next) => {
  try {
    return createUploader(folder).single(fieldName)(req, res, next);
  } catch (error) {
    return next(error);
  }
};

const deleteS3Object = async (key) => {
  if (!key) return null;
  const command = new DeleteObjectCommand({
    Bucket: env.awsBucketName,
    Key: key,
  });
  return s3Client.send(command);
};

const getPublicUrl = (key) => {
  return `https://${env.awsBucketName}.s3.${env.awsRegion}.amazonaws.com/${key}`;
};

module.exports = {
  s3Client,
  createUploader,
  uploadSingleImage,
  deleteS3Object,
  getPublicUrl,
};
```

---

## 7. Archivos a modificar

### 7.1. `src/modules/uploads/uploads.controller.js`

Cambiar `cloudinaryPublicId` por `s3Key`:

```diff
 const uploadCloudinaryImage = asyncHandler(async (req, res) => {
   res.status(201).json({
     data: {
-      imageUrl: req.file.path,
-      secureUrl: req.file.path,
+      imageUrl: req.file.location,
+      secureUrl: req.file.location,
-      cloudinaryPublicId: req.file.filename,
+      s3Key: req.file.key,
       originalName: req.file.originalname,
       mimetype: req.file.mimetype,
       size: req.file.size,
     },
   });
 });
```

> Nota: `req.file.location` contiene la URL pública del objeto en S3 y `req.file.key` contiene la ruta (ej: `chambaya/profiles/uuid.jpg`).

### 7.2. `src/modules/uploads/uploads.routes.js`

```diff
-const { uploadSingleImage } = require("../../services/cloudinary.service");
+const { uploadSingleImage } = require("../../services/s3.service");
```

### 7.3. Controladores que usan `deleteCloudinaryAsset`

Los siguientes archivos importan `deleteCloudinaryAsset` y referencian `cloudinaryPublicId`:

| Archivo | Cambio |
|---|---|
| `src/modules/workPosts/workPosts.controller.js` | Importar `deleteS3Object` en lugar de `deleteCloudinaryAsset`. Renombrar `cloudinaryPublicId` → `s3Key` |
| `src/modules/providerPosts/providerPosts.controller.js` | Ídem |
| `src/modules/conversations/conversations.controller.js` | Ídem |
| `src/modules/users/users.controller.js` | Ídem |
| `src/modules/reports/reports.controller.js` | Ídem |

Ejemplo de cambio típico en cada controlador:

```diff
-const { deleteCloudinaryAsset } = require("../../services/cloudinary.service");
+const { deleteS3Object } = require("../../services/s3.service");
```

Y donde se invoca:

```diff
-if (image.cloudinaryPublicId) {
-  deleteCloudinaryAsset(image.cloudinaryPublicId).catch(() => {});
+if (image.s3Key) {
+  deleteS3Object(image.s3Key).catch(() => {});
 }
```

### 7.4. `src/utils/validationSchemas.js`

Renombrar `cloudinaryPublicId` a `s3Key` en todos los esquemas de validación donde aparezca.

---

## 8. Esquema de Base de Datos (Prisma)

Actualmente los modelos guardan `imageUrl` como String y el `cloudinaryPublicId` se pasa desde el frontend al eliminar. Para S3 conviene guardar también la `s3Key` en la base de datos.

**Cambios recomendados en `prisma/schema.prisma`:**

En los modelos que tienen imágenes, agregar el campo `s3Key`:

```prisma
model WorkPostImage {
  id       Int    @id @default(autoincrement())
  imageUrl String
  s3Key    String // 👈 nuevo
  // ...
}

model ProviderPostImage {
  id       Int    @id @default(autoincrement())
  imageUrl String
  s3Key    String // 👈 nuevo
  // ...
}
```

> **Opcional:** Puedes mantener `imageUrl` como está (solo apuntará a S3 ahora) y no guardar `s3Key`, pero guardarlo facilita las eliminaciones posteriores.

Luego ejecutar:

```bash
npx prisma migrate dev --name add-s3-key
```

---

## 9. Migración de archivos existentes

Si ya hay imágenes en Cloudinary, debes migrarlas a S3.

### Script de migración

Crear `prisma/seed/migrateCloudinaryToS3.js`:

```javascript
// Script único para migrar imágenes de Cloudinary a S3
// 1. Descargar desde Cloudinary
// 2. Subir a S3
// 3. Actualizar registros en BD con nueva URL y s3Key

const cloudinary = require("cloudinary").v2;
const { S3Client, PutObjectCommand } = require("@aws-sdk/client-s3");
const { PrismaClient } = require("@prisma/client");
const https = require("https");
const path = require("path");
const crypto = require("crypto");

// Configurar según .env
require("dotenv").config();

const s3 = new S3Client({ region: process.env.AWS_REGION });
const prisma = new PrismaClient();

const BUCKET = process.env.AWS_BUCKET_NAME;

async function downloadFromCloudinary(url) {
  return new Promise((resolve, reject) => {
    https.get(url, (res) => {
      const chunks = [];
      res.on("data", (chunk) => chunks.push(chunk));
      res.on("end", () => resolve(Buffer.concat(chunks)));
      res.on("error", reject);
    });
  });
}

async function migrateImage(table, recordId, oldUrl) {
  const ext = path.extname(new URL(oldUrl).pathname) || ".jpg";
  const key = `chambaya/migrated/${crypto.randomUUID()}${ext}`;

  const buffer = await downloadFromCloudinary(oldUrl);

  await s3.send(new PutObjectCommand({
    Bucket: BUCKET,
    Key: key,
    Body: buffer,
    ContentType: `image/${ext.replace(".", "")}`,
  }));

  const newUrl = `https://${BUCKET}.s3.${process.env.AWS_REGION}.amazonaws.com/${key}`;

  await prisma[table].update({
    where: { id: recordId },
    data: { imageUrl: newUrl, s3Key: key },
  });

  console.log(`Migrated ${table}#${recordId}: ${oldUrl} → ${newUrl}`);
}

async function main() {
  // Migrar WorkPostImage
  const workImages = await prisma.workPostImage.findMany();
  for (const img of workImages) {
    await migrateImage("workPostImage", img.id, img.imageUrl);
  }

  // Migrar ProviderPostImage
  const providerImages = await prisma.providerPostImage.findMany();
  for (const img of providerImages) {
    await migrateImage("providerPostImage", img.id, img.imageUrl);
  }

  console.log("Migration complete!");
}

main()
  .catch(console.error)
  .finally(() => prisma.$disconnect());
```

> Ejecutar con: `node prisma/seed/migrateCloudinaryToS3.js`

---

## 10. Consideraciones post-migración

### 10.1. Preprocesamiento de imágenes con Sharp

Para no perder la optimización que daba Cloudinary, procesa las imágenes antes de subirlas:

```bash
npm install sharp
```

En `s3.service.js`, interceptar el buffer antes de enviarlo a S3 (requiere cambiar de `multer-s3` a buffer en memoria + subida manual):

```javascript
const sharp = require("sharp");

// Ejemplo: redimensionar y reducir calidad
const processedBuffer = await sharp(buffer)
  .resize(1200, 1200, { fit: "inside", withoutEnlargement: true })
  .jpeg({ quality: 80 })
  .toBuffer();
```

### 10.2. CDN con CloudFront (opcional)

Para recuperar la entrega global rápida:

1. Crear una **CloudFront Distribution**
2. Origin: el bucket S3
3. Usar la URL de CloudFront en lugar de la URL directa de S3
4. Opcional: **Lambda@Edge** para transformaciones on-the-fly (redimensionar por query param)

### 10.3. Costos

| Servicio | Almacenamiento | Ancho de banda | Transformaciones |
|---|---|---|---|
| Cloudinary | Incluye 25 GB gratis, luego ~$0.20/GB/mes | Incluido en planes | Incluidas |
| S3 | ~$0.023/GB/mes (estándar) | ~$0.09/GB salida | No incluye |
| CloudFront | N/A | ~$0.085/GB (más barato que S3 directo) | Lambda@Edge extra |

Con S3 + CloudFront sueles pagar menos si tienes mucho volumen.

---

## 11. Rollback

Si algo sale mal, puedes volver a Cloudinary:

1. **Restaurar `.env`** con las vars de Cloudinary
2. **Reinstalar dependencias:**
   ```bash
   npm install cloudinary multer-storage-cloudinary
   npm uninstall @aws-sdk/client-s3 @aws-sdk/lib-storage multer-s3
   ```
3. **Revertir el código** con git:
   ```bash
   git checkout HEAD~1 -- src/services/
   ```
4. **Ejecutar migración inversa** usando el mismo script de migración pero en dirección contraria (S3 → Cloudinary)

---

## 12. Resumen de archivos afectados

| Archivo | Acción |
|---|---|
| `src/services/cloudinary.service.js` | Eliminar |
| `src/services/s3.service.js` | **Crear** |
| `src/config/env.js` | Modificar (vars) |
| `src/modules/uploads/uploads.controller.js` | Modificar |
| `src/modules/uploads/uploads.routes.js` | Modificar (import) |
| `src/modules/workPosts/workPosts.controller.js` | Modificar |
| `src/modules/providerPosts/providerPosts.controller.js` | Modificar |
| `src/modules/conversations/conversations.controller.js` | Modificar |
| `src/modules/reports/reports.controller.js` | Modificar |
| `src/modules/users/users.controller.js` | Modificar |
| `src/utils/validationSchemas.js` | Modificar |
| `.env` | Modificar |
| `prisma/schema.prisma` | Modificar (agregar s3Key) |
| `prisma/seed/migrateCloudinaryToS3.js` | **Crear** (opcional) |
