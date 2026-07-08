import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ThrottlerModule } from '@nestjs/throttler';
import { ScheduleModule } from '@nestjs/schedule';
import { PrismaModule } from './prisma/prisma.module';
import { AuthModule } from './auth/auth.module';
import { ProblemsModule } from './problems/problems.module';
import { SubmissionsModule } from './submissions/submissions.module';
import { RatingsModule } from './ratings/ratings.module';
import { ContestsModule } from './contests/contests.module';
import { DraftsModule } from './drafts/drafts.module';
import { MeModule } from './me/me.module';
import { ReviewModule } from './review/review.module';
import { LessonsModule } from './lessons/lessons.module';
import { DesignModule } from './design/design.module';
import { AdminModule } from './admin/admin.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    ThrottlerModule.forRoot([{ name: 'default', ttl: 60_000, limit: 60 }]),
    ScheduleModule.forRoot(),
    PrismaModule,
    AuthModule,
    ProblemsModule,
    SubmissionsModule,
    RatingsModule,
    ContestsModule,
    DraftsModule,
    MeModule,
    ReviewModule,
    LessonsModule,
    DesignModule,
    AdminModule,
  ],
})
export class AppModule {}
