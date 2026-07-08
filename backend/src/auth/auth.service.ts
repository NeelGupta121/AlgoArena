import {
  Injectable,
  UnauthorizedException,
  NotFoundException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { OAuth2Client, TokenPayload } from 'google-auth-library';
import { createHash, randomBytes } from 'crypto';
import { User } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { DevOnlyGuard } from './dev-only.guard';

export interface AuthResult {
  accessToken: string;
  refreshToken: string;
  user: Pick<User, 'id' | 'email' | 'handle' | 'name' | 'avatarUrl' | 'role'>;
}

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);
  private readonly googleClient = new OAuth2Client();
  private readonly allowedAudiences: string[];

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {
    this.allowedAudiences = [
      this.config.get<string>('GOOGLE_CLIENT_ID_WEB'),
      this.config.get<string>('GOOGLE_CLIENT_ID_ANDROID'),
      this.config.get<string>('GOOGLE_CLIENT_ID_IOS'),
    ].filter((x): x is string => !!x);
  }

  /** Verify a Google ID token server-side (audience + issuer + expiry). */
  private async verifyGoogleToken(idToken: string): Promise<TokenPayload> {
    try {
      const ticket = await this.googleClient.verifyIdToken({
        idToken,
        audience: this.allowedAudiences,
      });
      const payload = ticket.getPayload();
      if (!payload?.sub || !payload.email) {
        throw new Error('token missing sub/email');
      }
      return payload;
    } catch (err) {
      this.logger.warn(`Google token verification failed: ${(err as Error).message}`);
      throw new UnauthorizedException('Invalid Google ID token');
    }
  }

  /** Verify Google identity, upsert the user, and issue our own tokens. */
  async loginWithGoogle(idToken: string): Promise<AuthResult> {
    const payload = await this.verifyGoogleToken(idToken);

    const user = await this.prisma.user.upsert({
      where: { googleId: payload.sub },
      update: {
        name: payload.name ?? undefined,
        avatarUrl: payload.picture ?? undefined,
      },
      create: {
        googleId: payload.sub,
        email: payload.email!,
        name: payload.name ?? payload.email!.split('@')[0],
        avatarUrl: payload.picture,
        handle: await this.generateUniqueHandle(payload.email!),
      },
    });

    return this.issueTokens(user);
  }

  /**
   * DEV ONLY: mint our token pair for an existing user by email, with NO credential
   * check. Intended for local testing (e.g. logging in as the seeded ADMIN to call
   * finalize). Guarded by DevOnlyGuard at the route; re-checked here as defense in
   * depth so it can never issue tokens in production even if a guard is misconfigured.
   */
  async devLogin(email: string): Promise<AuthResult> {
    if (!DevOnlyGuard.isEnabled(this.config)) {
      throw new NotFoundException(); // never in prod
    }
    const user = await this.prisma.user.findUnique({ where: { email } });
    if (!user) {
      throw new UnauthorizedException(`No user with email ${email} (seed the DB first)`);
    }
    this.logger.warn(
      `DEV LOGIN issued for ${email} (role=${user.role}) — non-production only`,
    );
    return this.issueTokens(user);
  }

  /** Rotate a refresh token: revoke the old, issue a fresh pair. */
  async refresh(rawRefreshToken: string): Promise<AuthResult> {
    const tokenHash = this.hash(rawRefreshToken);
    const record = await this.prisma.refreshToken.findUnique({
      where: { tokenHash },
      include: { user: true },
    });

    if (!record || record.revokedAt || record.expiresAt < new Date()) {
      throw new UnauthorizedException('Invalid or expired refresh token');
    }

    await this.prisma.refreshToken.update({
      where: { id: record.id },
      data: { revokedAt: new Date() },
    });

    return this.issueTokens(record.user);
  }

  async logout(rawRefreshToken: string): Promise<void> {
    const tokenHash = this.hash(rawRefreshToken);
    await this.prisma.refreshToken.updateMany({
      where: { tokenHash, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  private async issueTokens(user: User): Promise<AuthResult> {
    const accessToken = await this.jwt.signAsync(
      { sub: user.id, email: user.email, role: user.role },
      {
        secret: this.config.get<string>('JWT_ACCESS_SECRET'),
        expiresIn: this.config.get<string>('JWT_ACCESS_TTL') ?? '15m',
      },
    );

    // Opaque refresh token; only its hash is persisted.
    const refreshToken = randomBytes(48).toString('hex');
    const ttlDays = this.parseDays(this.config.get<string>('JWT_REFRESH_TTL') ?? '30d');
    await this.prisma.refreshToken.create({
      data: {
        userId: user.id,
        tokenHash: this.hash(refreshToken),
        expiresAt: new Date(Date.now() + ttlDays * 24 * 60 * 60 * 1000),
      },
    });

    return {
      accessToken,
      refreshToken,
      user: {
        id: user.id,
        email: user.email,
        handle: user.handle,
        name: user.name,
        avatarUrl: user.avatarUrl,
        role: user.role,
      },
    };
  }

  private hash(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }

  private async generateUniqueHandle(email: string): Promise<string> {
    const base = email.split('@')[0].replace(/[^a-zA-Z0-9_]/g, '').toLowerCase() || 'user';
    for (let i = 0; i < 5; i++) {
      const candidate = i === 0 ? base : `${base}${randomBytes(2).toString('hex')}`;
      const exists = await this.prisma.user.findUnique({ where: { handle: candidate } });
      if (!exists) return candidate;
    }
    return `${base}${randomBytes(4).toString('hex')}`;
  }

  private parseDays(ttl: string): number {
    const match = /^(\d+)d$/.exec(ttl.trim());
    return match ? parseInt(match[1], 10) : 30;
  }
}
