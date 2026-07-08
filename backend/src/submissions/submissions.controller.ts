import { Body, Controller, Get, Post, Query, UseGuards } from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import { SubmissionsService } from './submissions.service';
import { CreateSubmissionDto } from './dto/create-submission.dto';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { UserThrottlerGuard } from '../common/user-throttler.guard';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

// JwtAuthGuard runs first (populates req.user); UserThrottlerGuard keys limits on userId.
@UseGuards(JwtAuthGuard, UserThrottlerGuard)
@Controller('submissions')
export class SubmissionsController {
  constructor(private readonly submissions: SubmissionsService) {}

  // Full judge run against hidden tests — stricter limit.
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @Post()
  submit(@CurrentUser() user: AuthUser, @Body() dto: CreateSubmissionDto) {
    return this.submissions.submit(user.userId, dto);
  }

  // Sample-only scratch run — more generous.
  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @Post('run')
  run(@CurrentUser() user: AuthUser, @Body() dto: CreateSubmissionDto) {
    return this.submissions.runSamples(user.userId, dto);
  }

  @Get()
  list(@CurrentUser() user: AuthUser, @Query('problemId') problemId?: string) {
    return this.submissions.listForUser(user.userId, problemId);
  }
}
