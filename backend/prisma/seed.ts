import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import { hash } from 'bcryptjs';

const categories = {
  musica: 'Música',
  tecnologia: 'Tecnología',
  deportes: 'Deportes',
  cultura: 'Cultura',
  gastronomia: 'Gastronomía',
  conferencias: 'Conferencias',
};

type Entry = [
  key: string,
  category: keyof typeof categories,
  title: string,
  venue: string,
  city: string,
  hour: number,
  price: number,
  featured: boolean,
  description: string,
];

const events: Entry[] = [
  [
    'neon',
    'musica',
    'Festival Neón Andino',
    'Parque Simón Bolívar',
    'Bogotá',
    19,
    85000,
    true,
    'Una noche de sintetizadores, percusión y sonidos de los Andes. Tres bandas locales se alternan en el escenario al aire libre.',
  ],
  [
    'orbit',
    'tecnologia',
    'Órbita digital',
    'Plaza Mayor',
    'Medellín',
    9,
    49000,
    false,
    'Taller de prototipado de aplicaciones móviles para equipos creativos.',
  ],
  [
    'film',
    'cultura',
    'Cine bajo las estrellas',
    'La Tertulia',
    'Cali',
    18,
    0,
    true,
    'Cortometrajes colombianos y conversación con sus realizadoras en el jardín del museo. Trae una manta.',
  ],
  [
    'race',
    'deportes',
    '10K al amanecer',
    'Parque de la 93',
    'Bogotá',
    6,
    55000,
    false,
    'Carrera urbana con salida por grupos y música en la meta.',
  ],
  [
    'coffee',
    'gastronomia',
    'Ruta del café de origen',
    'Jardín Botánico',
    'Pereira',
    10,
    32000,
    false,
    'Aprende a reconocer aromas y métodos de preparación junto a productores de la región.',
  ],
  [
    'talk',
    'conferencias',
    'Ideas que conectan',
    'Teatro Adolfo Mejía',
    'Cartagena',
    14,
    70000,
    false,
    'Historias de emprendimiento y economía creativa del Caribe.',
  ],
  [
    'jazz',
    'musica',
    'Jazz junto al río',
    'Gran Malecón',
    'Barranquilla',
    18,
    65000,
    true,
    'Trompetas, bajos y tambores en una velada de jazz tropical frente al Magdalena.',
  ],
  [
    'bike',
    'deportes',
    'Pedal por la montaña',
    'Alto de Palmas',
    'Medellín',
    7,
    38000,
    false,
    'Recorrido de ciclismo recreativo con miradores y paradas de hidratación.',
  ],
  [
    'robot',
    'tecnologia',
    'Laboratorio de robótica',
    'Maloka',
    'Bogotá',
    11,
    28000,
    false,
    'Una jornada para construir pequeños robots en equipo.',
  ],
  [
    'art',
    'cultura',
    'Taller de grabado',
    'Casa de la Cultura',
    'Manizales',
    15,
    42000,
    false,
    'Explora texturas, tintas y formas en una sesión práctica de impresión artesanal.',
  ],
  [
    'flavors',
    'gastronomia',
    'Sabores del Pacífico',
    'Parque de los Poetas',
    'Cali',
    12,
    0,
    false,
    'Cocineras tradicionales comparten recetas e historias de la costa colombiana.',
  ],
  [
    'city',
    'conferencias',
    'Ciudades del mañana',
    'Teatro Santander',
    'Bucaramanga',
    16,
    36000,
    false,
    'Diálogos sobre diseño urbano, transporte sostenible y vida de barrio.',
  ],
];

async function seed() {
  const {
    NODE_ENV,
    SEED_USER_EMAIL,
    SEED_USER_PASSWORD: password,
  } = process.env;
  const email = SEED_USER_EMAIL?.trim().toLowerCase();
  if (
    !['test', 'development'].includes(NODE_ENV ?? '') ||
    !email ||
    !password ||
    password.length < 8 ||
    Buffer.byteLength(password) > 72
  ) {
    throw new Error('Revisa el entorno y las variables SEED_USER_*.');
  }
  const prisma = new PrismaClient();
  try {
    const account = {
      name: 'Valentina Ríos',
      email,
      passwordHash: await hash(password, 12),
    };
    // Medianoche del día de ejecución en Bogotá (UTC-5).
    const today = new Date(Date.now() - 5 * 3600000);
    today.setUTCHours(5, 0, 0, 0);
    await prisma.$transaction(async (tx) => {
      // Una colisión con otro correo aborta la transacción sin tocar al propietario.
      await tx.user.upsert({
        where: { demoKey: 'starter' },
        update: account,
        create: { ...account, demoKey: 'starter' },
      });
      const ids = new Map<string, number>();
      for (const [slug, name] of Object.entries(categories)) {
        const category = await tx.category.upsert({
          where: { slug },
          update: {},
          create: { slug, name },
        });
        ids.set(slug, category.id);
      }
      for (const [i, entry] of events.entries()) {
        const [
          imageKey,
          slug,
          title,
          location,
          city,
          hour,
          priceCop,
          featured,
          description,
        ] = entry;
        const startsAt = new Date(
          today.getTime() + ((i + 1) * 72 + hour) * 3600000,
        );
        const demoKey = 'starter-' + imageKey;
        const data = {
          title,
          description,
          location,
          city,
          startsAt,
          priceCop,
          featured,
          categoryId: ids.get(slug)!,
          capacity: 250,
          imageKey,
          status: 'PUBLISHED' as const,
        };
        await tx.event.upsert({
          where: { demoKey },
          update: data,
          create: { ...data, demoKey },
        });
      }
    });
    console.log('EventGo: usuario demo, 6 categorías y 12 eventos listos.');
  } finally {
    await prisma.$disconnect();
  }
}

seed().catch(() => {
  console.error(
    'Seed fallido. Verifica NODE_ENV (development o test), variables, migraciones y posibles conflictos de correo o categoría.',
  );
  process.exitCode = 1;
});
