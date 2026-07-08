import { Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { LessonsService } from './lessons.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

@UseGuards(JwtAuthGuard)
@Controller('lessons')
export class LessonsController {
  constructor(private readonly lessons: LessonsService) {}

  @Get()
  list(@CurrentUser() user: AuthUser) {
    return this.lessons.list(user.userId);
  }

  @Get(':slug')
  get(@CurrentUser() user: AuthUser, @Param('slug') slug: string) {
    return this.lessons.get(user.userId, slug);
  }

  @Post(':slug/complete')
  complete(@CurrentUser() user: AuthUser, @Param('slug') slug: string) {
    return this.lessons.complete(user.userId, slug);
  }
}
