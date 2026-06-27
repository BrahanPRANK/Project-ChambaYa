const normalizeSearch = (value = "") =>
  value
    .toString()
    .trim()
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "");

const professionAliases = [
  {
    keys: ["electricista", "electrico", "electricidad", "luz", "cableado"],
    terms: ["electricista", "eléctrico", "electrico", "electricidad"],
  },
  {
    keys: ["gasfitero", "gasfiteria", "plomero", "plomeria", "tuberia", "agua"],
    terms: ["gasfitero", "gasfitería", "gasfiteria", "plomero", "plomería"],
  },
  {
    keys: ["albanil", "albanileria", "construccion", "cemento", "ladrillo"],
    terms: ["albañil", "albanil", "albañilería", "albanileria", "construcción"],
  },
  {
    keys: ["carpintero", "carpinteria", "madera", "muebles"],
    terms: ["carpintero", "carpintería", "carpinteria", "madera"],
  },
  {
    keys: ["pintor", "pintura", "pintar"],
    terms: ["pintor", "pintura"],
  },
  {
    keys: ["soldador", "soldadura", "metal", "rejas"],
    terms: ["soldador", "soldadura", "metal"],
  },
  {
    keys: ["jardinero", "jardineria", "jardin", "plantas"],
    terms: ["jardinero", "jardinería", "jardineria", "jardín", "jardin"],
  },
  {
    keys: ["tecnico", "celular", "celulares", "telefono", "telefonos", "movil"],
    terms: ["técnico", "tecnico", "celulares", "teléfono", "telefono"],
  },
];

const expandSearchTerms = (value = "") => {
  const normalized = normalizeSearch(value);
  if (!normalized) return [];

  const words = normalized.split(/\s+/).filter(Boolean);
  const terms = new Set([value.trim(), normalized, ...words]);

  for (const alias of professionAliases) {
    if (alias.keys.some((key) => normalized.includes(key))) {
      alias.terms.forEach((term) => terms.add(term));
    }
  }

  return [...terms].filter(Boolean);
};

module.exports = {
  expandSearchTerms,
  normalizeSearch,
};
