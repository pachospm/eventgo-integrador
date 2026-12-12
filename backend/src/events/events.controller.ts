import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { JwtGuard } from '../auth/jwt.guard';
import { EventsService } from './events.service';
import { ListEventsDto } from './list-events.dto';

@Controller('events')
@ApiBearerAuth()
@UseGuards(JwtGuard)
export class EventsController {
  constructor(private readonly events: EventsService) {}
  @Get()
  @ApiOperation({
    summary: 'Catálogo de eventos publicados y próximos por fecha',
  })
  findAll(@Query() filters: ListEventsDto) {
    return this.events.findAll(filters);
  }
}
