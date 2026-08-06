import { PrismaClient } from "../src/generated/prisma/client";
import { PrismaMariaDb } from "@prisma/adapter-mariadb";

const adapter = new PrismaMariaDb(process.env.DATABASE_URL!);
const prisma = new PrismaClient({ adapter });

// Official PSGC barangay lists per municipality — sourced from PhilAtlas
// (philatlas.com), since the legacy PHP app's 3 hardcoded JS copies are not
// part of this repo. See PROJECT_DOCUMENTATION.md §8.
const barangaysByMunicipality: Record<string, string[]> = {
  N: [
    "Adrialuna", "Andres Ilagan", "Antipolo", "Apitong", "Arangin", "Aurora",
    "Bacungan", "Bagong Buhay", "Balite", "Bancuro", "Banuton", "Barcenaga",
    "Bayani", "Buhangin", "Caburo", "Concepcion", "Dao", "Del Pilar",
    "Estrella", "Evangelista", "Gamao", "General Esco", "Herrera", "Inarawan",
    "Kalinisan", "Laguna", "Mabini", "Magtibay", "Mahabang Parang", "Malaya",
    "Malinao", "Malvar", "Masagana", "Masaguing", "Melgar A", "Melgar B",
    "Metolza", "Montelago", "Montemayor", "Motoderazo", "Mulawin",
    "Nag-iba I", "Nag-iba II", "Pagkakaisa", "Paitan", "Paniquian",
    "Pinagsabangan I", "Pinagsabangan II", "Piñahan", "Poblacion I",
    "Poblacion II", "Poblacion III", "Sampaguita", "San Agustin I",
    "San Agustin II", "San Andres", "San Antonio", "San Carlos", "San Isidro",
    "San Jose", "San Luis", "San Nicolas", "San Pedro", "Santa Cruz",
    "Santa Isabel", "Santa Maria", "Santiago", "Santo Niño", "Tagumpay",
    "Tigkan",
  ],
  V: [
    "Alcate", "Antonino", "Babangonan", "Bagong Buhay", "Bagong Silang",
    "Bambanin", "Bethel", "Canaan", "Concepcion", "Duongan", "Jose Leido Jr.",
    "Loyal", "Mabini", "Macatoc", "Malabo", "Merit", "Ordovilla", "Pakyas",
    "Poblacion I", "Poblacion II", "Poblacion III", "Poblacion IV",
    "Sampaguita", "San Antonio", "San Cristobal", "San Gabriel",
    "San Gelacio", "San Isidro", "San Juan", "San Narciso", "Urdaneta",
    "Villa Cerveza",
  ],
  S: [
    "Bagsok", "Batong Dalig", "Bayuin", "Bugtong na Tuog", "Calocmoy",
    "Calubayan", "Catiningan", "Fortuna", "Happy Valley", "Leuteboro I",
    "Leuteboro II", "Ma. Concepcion", "Mabuhay I", "Mabuhay II", "Malugay",
    "Matungao", "Monteverde", "Pasi I", "Pasi II", "Santo Domingo", "Subaan",
    "Villareal", "Zone I", "Zone II", "Zone III", "Zone IV",
  ],
  P: [
    "Bacawan", "Bacungan", "Batuhan", "Bayanan", "Biga", "Buhay na Tubig",
    "Calima", "Calubasanhon", "Campamento", "Casiligan", "Malibago",
    "Maluanluan", "Matulatula", "Misong", "Pahilahan", "Panikihan", "Pula",
    "Puting Cacao", "Tagbakin", "Tagumpay", "Tiguihan", "Zone I", "Zone II",
  ],
};

async function main() {
  await prisma.municipality.createMany({
    data: [
      { code: "N", name: "Naujan" },
      { code: "V", name: "Victoria" },
      { code: "S", name: "Socorro" },
      { code: "P", name: "Pola" },
    ],
    skipDuplicates: true,
  });

  for (const [municipalityCode, names] of Object.entries(barangaysByMunicipality)) {
    await prisma.barangay.createMany({
      data: names.map((name) => ({ municipalityCode, name })),
      skipDuplicates: true,
    });
  }

  // TODO: violation_categories seed data still missing — no rows exist yet
  // in docs/schema.sql; pull the authoritative list from the legacy PHP app
  // (see PROJECT_DOCUMENTATION.md §8) before going live.
}

main()
  .then(async () => {
    await prisma.$disconnect();
  })
  .catch(async (e) => {
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
  });
