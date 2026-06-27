const prisma = require("../../src/config/prisma");
const { hashPassword } = require("../../src/utils/password");

const professions = [
  "Electricista",
  "Carpintero",
  "Albañil",
  "Pintor",
  "Gasfitero",
  "Soldador",
  "Jardinero",
  "Tecnico de celulares",
  "Tecnico electricista",
  "Instalador de camaras",
  "Tecnico en redes",
  "Cerrajero",
  "Mecanico",
  "Tecnico automotriz",
  "Plomero",
  "Drywall",
  "Enchapador",
  "Maestro de obra",
  "Operario de limpieza",
  "Fumigador",
  "Mudanzas",
  "Cargador",
  "Chofer",
  "Repartidor",
  "Cocinero",
  "Pastelero",
  "Niñera",
  "Cuidador de adulto mayor",
  "Costurera",
  "Tapicero",
  "Vidriero",
  "Tecnico de computadoras",
  "Disenador grafico",
  "Fotografo",
  "Eventos",
  "Manicurista",
  "Peluquero",
  "Barbero",
  "Maquillador",
];

const districts = [
  "Arequipa",
  "Alto Selva Alegre",
  "Cayma",
  "Cerro Colorado",
  "Characato",
  "Jacobo Hunter",
  "Jose Luis Bustamante y Rivero",
  "Mariano Melgar",
  "Miraflores",
  "Paucarpata",
  "Sachaca",
  "Socabaya",
  "Tiabaya",
  "Uchumayo",
  "Yanahuara",
  "Yura",
];

const slugify = (value) =>
  value
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");

async function main() {
  for (const name of professions) {
    await prisma.profession.upsert({
      where: { slug: slugify(name) },
      update: { name, isActive: true },
      create: { name, slug: slugify(name) },
    });
  }

  for (const name of districts) {
    await prisma.district.upsert({
      where: { name },
      update: { isActive: true },
      create: { name },
    });
  }

  if (process.env.ADMIN_EMAIL && process.env.ADMIN_PASSWORD) {
    const adminUser = await prisma.user.upsert({
      where: { email: process.env.ADMIN_EMAIL.toLowerCase() },
      update: {
        name: process.env.ADMIN_NAME || "Admin ChambaYa",
        isEmailVerified: true,
        isActive: true,
      },
      create: {
        email: process.env.ADMIN_EMAIL.toLowerCase(),
        password: await hashPassword(process.env.ADMIN_PASSWORD),
        name: process.env.ADMIN_NAME || "Admin ChambaYa",
        isEmailVerified: true,
        isActive: true,
      },
    });

    await prisma.admin.upsert({
      where: { userId: adminUser.id },
      update: { role: "ADMIN", isActive: true },
      create: { userId: adminUser.id, role: "ADMIN" },
    });
  }

  console.log("Seed completed");
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
