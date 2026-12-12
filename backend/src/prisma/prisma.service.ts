import { Injectable, OnModuleDestroy } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';

@Injectable()
export class PrismaService extends PrismaClient implements OnModuleDestroy {
  // Conexión diferida para que health también responda si PostgreSQL no arrancó.
  async onModuleDestroy() {
    await this.$disconnect();
  }
}
