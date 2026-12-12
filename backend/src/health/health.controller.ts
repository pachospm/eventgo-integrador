import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiServiceUnavailableResponse } from '@nestjs/swagger';
import { HealthService } from './health.service';

@Controller('health')
export class HealthController {
  constructor(private readonly health: HealthService) {}

  @Get()
  @ApiOperation({ summary: 'Disponibilidad de la API y PostgreSQL' })
  @ApiServiceUnavailableResponse({ description: 'Base de datos no disponible' })
  check() {
    return this.health.check();
  }
}
