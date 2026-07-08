import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { IsInt, Max, Min } from 'class-validator';
import { ReviewService } from './review.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

class GradeDto {
  @IsInt()
  @Min(0)
  @Max(5)
  quality!: number;
}

@UseGuards(JwtAuthGuard)
@Controller('review')
export class ReviewController {
  constructor(private readonly review: ReviewService) {}

  @Get()
  queue(@CurrentUser() user: AuthUser) {
    return this.review.queue(user.userId);
  }

  @Post(':problemId/grade')
  grade(
    @CurrentUser() user: AuthUser,
    @Param('problemId') problemId: string,
    @Body() dto: GradeDto,
  ) {
    return this.review.grade(user.userId, problemId, dto.quality);
  }
}
