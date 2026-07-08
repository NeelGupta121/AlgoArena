import { Module } from '@nestjs/common';
import { SubmissionsService } from './submissions.service';
import { SubmissionsController } from './submissions.controller';
import { Judge0Service } from './judge0.service';
import { RatingsModule } from '../ratings/ratings.module';
import { ContestsModule } from '../contests/contests.module';
import { ReviewModule } from '../review/review.module';

@Module({
  imports: [RatingsModule, ContestsModule, ReviewModule],
  controllers: [SubmissionsController],
  providers: [SubmissionsService, Judge0Service],
})
export class SubmissionsModule {}
