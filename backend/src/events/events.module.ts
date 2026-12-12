import { AuthModule } from '../auth/auth.module';
import { Module } from '@nestjs/common';
import { EventsService } from './events.service';
import { EventsController } from './events.controller';

@Module({
  imports: [AuthModule],
  providers: [EventsService],
  controllers: [EventsController],
})
export class EventsModule {}
