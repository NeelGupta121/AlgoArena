import { Injectable } from '@nestjs/common';
import { ThrottlerGuard } from '@nestjs/throttler';

/**
 * Rate-limit per authenticated user rather than per IP (many users can share an
 * IP behind NAT / a school network). Falls back to IP when unauthenticated.
 * Requires JwtAuthGuard to run first so `req.user` is populated.
 */
@Injectable()
export class UserThrottlerGuard extends ThrottlerGuard {
  protected async getTracker(req: Record<string, any>): Promise<string> {
    return req.user?.userId ?? req.ip;
  }
}
