import { Injectable } from '@nestjs/common';
import type { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import type { ListEventsDto } from './list-events.dto';

@Injectable()
export class EventsService {
  constructor(private readonly prisma: PrismaService) {}

  async findAll({ page, limit, categoryId, featured, search }: ListEventsDto) {
    const where: Prisma.EventWhereInput = {
      status: 'PUBLISHED',
      startsAt: { gte: new Date() },
      categoryId,
      featured,
    };
    if (search) {
      // Tratar los comodines de LIKE como texto escrito por el usuario.
      const term = {
        contains: search.replace(/[\\%_]/g, '\\$&'),
        mode: 'insensitive' as const,
      };
      where.OR = [
        { title: term },
        { description: term },
        { city: term },
        { location: term },
      ];
    }
    const [total, data] = await this.prisma.$transaction(
      [
        this.prisma.event.count({ where }),
        this.prisma.event.findMany({
          where,
          orderBy: [{ startsAt: 'asc' }, { id: 'asc' }],
          skip: (page - 1) * limit,
          take: limit,
          select: {
            id: true,
            title: true,
            description: true,
            city: true,
            location: true,
            startsAt: true,
            priceCop: true,
            currency: true,
            imageUrl: true,
            imageKey: true,
            featured: true,
            category: { select: { id: true, name: true, slug: true } },
          },
        }),
      ],
      { isolationLevel: 'RepeatableRead' },
    );
    return {
      data,
      meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }
}
