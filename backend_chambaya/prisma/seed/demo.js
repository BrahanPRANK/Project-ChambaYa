const prisma = require("../../src/config/prisma");
const { hashPassword } = require("../../src/utils/password");

const clientPassword = "user123";
const providerPassword = "proveedor123";

const professions = [
  "Electricista",
  "Carpintero",
  "Albañil",
  "Pintor",
  "Gasfitero",
  "Soldador",
  "Jardinero",
  "Técnico de celulares",
  "Técnico electricista",
  "Instalador de cámaras",
  "Técnico en redes",
  "Cerrajero",
  "Mecánico",
  "Técnico automotriz",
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
  "Técnico de computadoras",
  "Diseñador gráfico",
  "Fotógrafo",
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
  "José Luis Bustamante y Rivero",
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

const workImages = [
  "https://images.unsplash.com/photo-1504307651254-35680f356dfd?w=1200&q=80",
  "https://images.unsplash.com/photo-1581094794329-c8112a89af12?w=1200&q=80",
  "https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=1200&q=80",
  "https://images.unsplash.com/photo-1581578731548-c64695cc6952?w=1200&q=80",
  "https://images.unsplash.com/photo-1600566753190-17f0baa2a6c3?w=1200&q=80",
];

const portfolioImages = [
  "https://images.unsplash.com/photo-1503387762-592deb58ef4e?w=1200&q=80",
  "https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=1200&q=80",
  "https://images.unsplash.com/photo-1600566752355-35792bedcfea?w=1200&q=80",
  "https://images.unsplash.com/photo-1517581177682-a085bb7ffb15?w=1200&q=80",
  "https://images.unsplash.com/photo-1604762524889-3e2fcc145683?w=1200&q=80",
];

const slugify = (value) =>
  value
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");

const pick = (items, index) => items[index % items.length];

async function clearDatabase() {
  await prisma.auditLog.deleteMany();
  await prisma.profileVerificationRequest.deleteMany();
  await prisma.report.deleteMany();
  await prisma.premiumEntitlement.deleteMany();
  await prisma.payment.deleteMany();
  await prisma.deviceToken.deleteMany();
  await prisma.notification.deleteMany();
  await prisma.review.deleteMany();
  await prisma.deal.deleteMany();
  await prisma.message.deleteMany();
  await prisma.conversationParticipant.deleteMany();
  await prisma.conversation.deleteMany();
  await prisma.application.deleteMany();
  await prisma.providerPostComment.deleteMany();
  await prisma.providerPostLike.deleteMany();
  await prisma.providerPostImage.deleteMany();
  await prisma.providerPost.deleteMany();
  await prisma.workPostProfession.deleteMany();
  await prisma.workPostImage.deleteMany();
  await prisma.workPost.deleteMany();
  await prisma.userSecondaryProfession.deleteMany();
  await prisma.userPresence.deleteMany();
  await prisma.refreshToken.deleteMany();
  await prisma.passwordResetToken.deleteMany();
  await prisma.emailVerificationToken.deleteMany();
  await prisma.admin.deleteMany();
  await prisma.user.deleteMany();
  await prisma.profession.deleteMany();
  await prisma.district.deleteMany();
}

async function seedCatalog() {
  const districtRows = [];
  for (const name of districts) {
    districtRows.push(
      await prisma.district.create({
        data: { name, province: "Arequipa", isActive: true },
      })
    );
  }

  const professionRows = [];
  for (const name of professions) {
    professionRows.push(
      await prisma.profession.create({
        data: { name, slug: slugify(name), isActive: true },
      })
    );
  }

  return { districtRows, professionRows };
}

async function createAdmin() {
  const email = (process.env.ADMIN_EMAIL || "xuper497@gmail.com").toLowerCase();
  const password = process.env.ADMIN_PASSWORD || "admin123";
  const adminUser = await prisma.user.create({
    data: {
      email,
      password: await hashPassword(password),
      name: process.env.ADMIN_NAME || "Admin ChambaYa",
      description: "Cuenta administradora para revisar verificaciones, reportes y moderación.",
      isEmailVerified: true,
      isActive: true,
      profilePicture: "https://i.pravatar.cc/240?img=12",
    },
  });

  await prisma.admin.create({
    data: { userId: adminUser.id, role: "ADMIN", isActive: true },
  });

  await prisma.notification.create({
    data: {
      userId: adminUser.id,
      type: "PREMIUM_ACTIVATED",
      title: "Panel admin listo",
      body: "Tienes verificaciones, reportes y usuarios demo para probar.",
    },
  });

  return adminUser;
}

async function createUsers({ districtRows, professionRows, clientPasswordHash, providerPasswordHash }) {
  const clients = [];
  const providers = [];

  for (let index = 1; index <= 10; index += 1) {
    clients.push(
      await prisma.user.create({
        data: {
          email: `user${index}@gmail.com`,
          password: clientPasswordHash,
          name: `Usuario ${index}`,
          profilePicture: `https://i.pravatar.cc/240?img=${20 + index}`,
          description: `Cliente demo ${index}. Busca servicios confiables en Arequipa.`,
          districtId: pick(districtRows, index).id,
          isEmailVerified: true,
          isActive: true,
        },
      })
    );
  }

  for (let index = 1; index <= 10; index += 1) {
    const mainProfession = pick(professionRows, index - 1);
    const secondaryA = pick(professionRows, index + 4);
    const secondaryB = pick(professionRows, index + 12);
    const isPremium = index <= 4;
    const provider = await prisma.user.create({
      data: {
        email: `proveedor${index}@gmail.com`,
        password: providerPasswordHash,
        name: `Proveedor ${index}`,
        profilePicture: `https://i.pravatar.cc/240?img=${40 + index}`,
        description: `Proveedor demo especializado en ${mainProfession.name}. Atención puntual, trato claro y trabajos garantizados.`,
        yearsExperience: 2 + index,
        districtId: pick(districtRows, index + 2).id,
        mainProfessionId: mainProfession.id,
        availability: index % 3 === 0 ? "BUSY" : "AVAILABLE",
        isEmailVerified: true,
        isActive: true,
        isPremium,
        premiumExpiresAt: isPremium ? new Date(Date.now() + 1000 * 60 * 60 * 24 * 30) : null,
        averageRating: Number((4.1 + (index % 5) * 0.15).toFixed(2)),
        totalReviews: 3 + index,
        completedDeals: index,
        secondaryProfessions: {
          create: [
            { professionId: secondaryA.id },
            { professionId: secondaryB.id },
          ],
        },
      },
    });
    providers.push(provider);
  }

  return { clients, providers };
}

async function createWorkPosts({ clients, providers, districtRows, professionRows }) {
  const workPosts = [];
  const titles = [
    "Instalación eléctrica para departamento",
    "Pintado completo de sala y habitaciones",
    "Reparación de tuberías en cocina",
    "Armado de muebles de melamina",
    "Mantenimiento de jardín y poda",
    "Instalación de cámaras de seguridad",
    "Limpieza profunda para mudanza",
    "Revisión técnica de computadora",
    "Servicio de cerrajería urgente",
    "Enchapado de baño pequeño",
  ];

  for (let index = 0; index < 20; index += 1) {
    const client = pick(clients, index);
    const profession = pick(professionRows, index);
    const secondaryProfession = pick(professionRows, index + 8);
    const workPost = await prisma.workPost.create({
      data: {
        clientId: client.id,
        districtId: pick(districtRows, index + 1).id,
        title: `${pick(titles, index)} ${index + 1}`,
        description:
          index % 4 === 0
            ? "Necesito un proveedor responsable. El precio puede ser a tratar según evaluación presencial."
            : "Busco atención esta semana, con materiales coordinados antes de iniciar el trabajo.",
        budget: index % 4 === 0 ? null : 80 + index * 15,
        urgency: index % 3 === 0 ? "HIGH" : index % 3 === 1 ? "MEDIUM" : "LOW",
        status: "ACTIVE",
        createdAt: new Date(Date.now() - 1000 * 60 * 60 * (index + 2)),
        images: {
          create: [{ imageUrl: pick(workImages, index), sortOrder: 0 }],
        },
        professions: {
          create: [
            { professionId: profession.id },
            { professionId: secondaryProfession.id },
          ],
        },
      },
    });
    workPosts.push(workPost);
  }

  for (let index = 0; index < workPosts.length; index += 1) {
    const provider = pick(providers, index);
    const status = index % 5 === 0 ? "ACCEPTED" : index % 7 === 0 ? "REJECTED" : "PENDING";
    await prisma.application.create({
      data: {
        workPostId: workPosts[index].id,
        providerId: provider.id,
        status,
      },
    });
  }

  return workPosts;
}

async function createProviderPosts({ clients, providers }) {
  for (let index = 0; index < providers.length; index += 1) {
    const provider = providers[index];
    for (let postIndex = 0; postIndex < 2; postIndex += 1) {
      const providerPost = await prisma.providerPost.create({
        data: {
          providerId: provider.id,
          description:
            postIndex === 0
              ? "Trabajo terminado con acabados limpios y revisión final junto al cliente."
              : "Antes y después de una atención coordinada por ChambaYa.",
          status: "ACTIVE",
          createdAt: new Date(Date.now() - 1000 * 60 * 60 * (index * 3 + postIndex + 1)),
          images: {
            create: [{ imageUrl: pick(portfolioImages, index + postIndex), sortOrder: 0 }],
          },
        },
      });

      await prisma.providerPostLike.create({
        data: {
          providerPostId: providerPost.id,
          userId: pick(clients, index + postIndex).id,
        },
      });

      await prisma.providerPostComment.create({
        data: {
          providerPostId: providerPost.id,
          userId: pick(clients, index + postIndex + 2).id,
          content: "Se ve un trabajo ordenado. Guardaré el contacto para una próxima atención.",
        },
      });
    }
  }
}

async function createConversations({ clients, providers, workPosts }) {
  for (let index = 0; index < 5; index += 1) {
    const client = clients[index];
    const provider = providers[index];
    const conversation = await prisma.conversation.create({
      data: {
        type: "WORK_POST",
        workPostId: workPosts[index].id,
        participants: {
          create: [{ userId: client.id }, { userId: provider.id }],
        },
      },
    });

    await prisma.message.createMany({
      data: [
        {
          conversationId: conversation.id,
          senderId: client.id,
          content: "Hola, vi tu perfil. ¿Podrías revisar este trabajo?",
          createdAt: new Date(Date.now() - 1000 * 60 * (40 - index)),
        },
        {
          conversationId: conversation.id,
          senderId: provider.id,
          content: "Hola, claro. Puedo ayudarte y coordinar una visita.",
          createdAt: new Date(Date.now() - 1000 * 60 * (30 - index)),
        },
      ],
    });

    await prisma.notification.create({
      data: {
        userId: provider.id,
        type: "NEW_MESSAGE",
        title: "Nuevo mensaje",
        body: `${client.name} te escribió por un trabajo.`,
        relatedEntityType: "conversation",
        relatedEntityId: conversation.id,
      },
    });
  }
}

async function main() {
  console.log("Resetting database...");
  await clearDatabase();

  console.log("Creating catalog...");
  const catalog = await seedCatalog();
  const clientPasswordHash = await hashPassword(clientPassword);
  const providerPasswordHash = await hashPassword(providerPassword);

  console.log("Creating admin...");
  await createAdmin();

  console.log("Creating demo users...");
  const users = await createUsers({ ...catalog, clientPasswordHash, providerPasswordHash });

  console.log("Creating work posts...");
  const workPosts = await createWorkPosts({ ...users, ...catalog });

  console.log("Creating provider posts...");
  await createProviderPosts(users);

  console.log("Creating conversations...");
  await createConversations({ ...users, workPosts });

  console.log("Demo seed completed");
  console.log({
    admin: process.env.ADMIN_EMAIL || "xuper497@gmail.com",
    adminPassword: process.env.ADMIN_PASSWORD || "admin123",
    clientRange: "user1@gmail.com - user10@gmail.com",
    providerRange: "proveedor1@gmail.com - proveedor10@gmail.com",
    clientPassword,
    providerPassword,
  });
}

main()
  .catch((error) => {
    console.error(error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
