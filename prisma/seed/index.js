const prisma = require("../../src/config/prisma");

const professions = [
  "Electricista",
  "Carpintero",
  "Albanil",
  "Pintor",
  "Gasfitero",
  "Ayudante general",
  "Escultor",
  "Soldador",
  "Jardinero",
  "Tecnico de celulares",
  "Tecnico de computadoras",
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
