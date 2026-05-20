const prisma = require("../../config/prisma");
const asyncHandler = require("../../utils/asyncHandler");
const pick = require("../../utils/pick");

const listDistricts = asyncHandler(async (req, res) => {
  const districts = await prisma.district.findMany({
    where: { isActive: true },
    orderBy: { name: "asc" },
  });

  res.json({ data: districts });
});

const createDistrict = asyncHandler(async (req, res) => {
  const district = await prisma.district.create({
    data: pick(req.body, ["name", "province", "region", "isActive"]),
  });

  res.status(201).json({ data: district });
});

const listProfessions = asyncHandler(async (req, res) => {
  const search = req.query.search?.trim();

  const professions = await prisma.profession.findMany({
    where: {
      isActive: true,
      ...(search ? { name: { contains: search, mode: "insensitive" } } : {}),
    },
    orderBy: { name: "asc" },
  });

  res.json({ data: professions });
});

const createProfession = asyncHandler(async (req, res) => {
  const name = req.body.name?.trim();
  const slug =
    req.body.slug ||
    name
      ?.toLowerCase()
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-|-$/g, "");

  const profession = await prisma.profession.create({
    data: {
      name,
      slug,
      isActive: req.body.isActive ?? true,
    },
  });

  res.status(201).json({ data: profession });
});

module.exports = {
  listDistricts,
  createDistrict,
  listProfessions,
  createProfession,
};
