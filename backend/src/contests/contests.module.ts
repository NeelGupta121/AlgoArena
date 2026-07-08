import { Module } from '@nestjs/common';
import { ContestsService } from './contests.service';
import { ContestsController } from './contests.controller';
import { ContestsScheduler } from './contests-scheduler.service';

@Module({
  controllers: [ContestsController],
  providers: [ContestsService, ContestsScheduler],
  exports: [ContestsService],
})
export class ContestsModule {}
