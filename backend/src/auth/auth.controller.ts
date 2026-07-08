import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { AuthService } from './auth.service';
import { DevLoginDto, GoogleLoginDto, RefreshDto } from './dto/auth.dto';
import { JwtAuthGuard } from './jwt-auth.guard';
import { DevOnlyGuard } from './dev-only.guard';
import { CurrentUser, AuthUser } from './current-user.decorator';
import { PrismaService } from '../prisma/prisma.service';

@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly prisma: PrismaService,
  ) {}

  /** Exchange a Google ID token for AlgoArena access + refresh tokens. */
  @Post('google')
  google(@Body() dto: GoogleLoginDto) {
    return this.auth.loginWithGoogle(dto.idToken);
  }

  /**
   * DEV ONLY (non-prod): mint tokens for an existing (seeded) user by email — no
   * credential check. Returns 404 in production (DevOnlyGuard). Use it to log in as
   * the seeded ADMIN and call POST /contests/:id/finalize:
   *   curl -X POST .../auth/dev-login -H 'content-type: application/json' \
   *        -d '{"email":"alice@algoarena.dev"}'
   */
  @UseGuards(DevOnlyGuard)
  @Post('dev-login')
  devLogin(@Body() dto: DevLoginDto) {
    return this.auth.devLogin(dto.email);
  }

  @Post('refresh')
  refresh(@Body() dto: RefreshDto) {
    return this.auth.refresh(dto.refreshToken);
  }

  @Post('logout')
  async logout(@Body() dto: RefreshDto) {
    await this.auth.logout(dto.refreshToken);
    return { ok: true };
  }

  /** Current authenticated user's profile. */
  @UseGuards(JwtAuthGuard)
  @Get('me')
  me(@CurrentUser() user: AuthUser) {
    return this.prisma.user.findUnique({
      where: { id: user.userId },
      select: {
        id: true,
        email: true,
        handle: true,
        name: true,
        avatarUrl: true,
        role: true,
        streakCount: true,
      },
    });
  }
}
