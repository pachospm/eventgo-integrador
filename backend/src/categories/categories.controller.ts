import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtGuard } from '../auth/jwt.guard';
import { CategoriesService } from './categories.service';

@Controller('categories')
@ApiBearerAuth()
@UseGuards(JwtGuard)
export class CategoriesController {
  constructor(private readonly categories: CategoriesService) {}
  @Get()
  @ApiOperation({ summary: 'Categorías del catálogo' })
  findAll() {
    return this.categories.findAll();
  }
}
