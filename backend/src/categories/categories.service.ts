import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class CategoriesService {
  constructor(private readonly db: PrismaService) {}

  findAll() {
    return this.db.category.findMany({
      orderBy: { id: 'asc' },
      select: { id: true, name: true, slug: true },
    });
  }
}
