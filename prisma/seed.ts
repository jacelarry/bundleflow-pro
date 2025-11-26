
import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function main() {
  await prisma.bundle.createMany({
    data: [
      { code: "*544*4*10#", name: "10 bob bundle", price: 10 },
      { code: "*544*4*20#", name: "20 bob bundle", price: 20 },
      { code: "*544*4*50#", name: "50 bob bundle", price: 50 },
      { code: "*544*4*100#", name: "100 bob bundle", price: 100 },
    ],
    skipDuplicates: true
  });
  console.log("Bundles seeded");
}
main().finally(()=>prisma.$disconnect());
