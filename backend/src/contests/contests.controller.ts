import { Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { Role } from '@prisma/client';
import { ContestsService } from './contests.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { RolesGuard } from '../auth/roles.guard';
import { Roles } from '../auth/roles.decorator';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

@Controller('contests')
export class ContestsController {
  constructor(private readonly contests: ContestsService) {}

  @Get()
  list() {
    return this.contests.list();
  }

  @Get(':slug')
  get(@Param('slug') slug: string) {
    return this.contests.getBySlug(slug);
  }

  @Get(':slug/standings')
  standings(@Param('slug') slug: string) {
    return this.contests.standingsBySlug(slug);
  }

  @UseGuards(JwtAuthGuard)
  @Post(':id/join')
  join(@CurrentUser() user: AuthUser, @Param('id') id: string) {
    return this.contests.join(user.userId, id);
  }

  // Admin-only manual override. Recomputes ranks + writes Glicko-2 deltas.
  // Normally the scheduler finalizes automatically at endsAt (ContestsScheduler).
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(Role.ADMIN)
  @Post(':id/finalize')
  finalize(@Param('id') id: string) {
    return this.contests.finalize(id);
  }
}
