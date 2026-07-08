import { Controller, Get, UseGuards } from '@nestjs/common';
import { RatingsService } from './ratings.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

@Controller()
export class RatingsController {
  constructor(private readonly ratings: RatingsService) {}

  @Get('leaderboard')
  leaderboard() {
    return this.ratings.leaderboard();
  }

  @UseGuards(JwtAuthGuard)
  @Get('ratings/me')
  me(@CurrentUser() user: AuthUser) {
    return this.ratings.myRating(user.userId);
  }
}
