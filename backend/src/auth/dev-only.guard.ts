import {
  CanActivate,
  ExecutionContext,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

/**
 * Allows a route ONLY in non-production environments.
 *
 * - In production this is a HARD, NON-OVERRIDABLE block: no env var can turn it on.
 *   It throws NotFoundException so the route is indistinguishable from one that does
 *   not exist (we never confirm a dev-only auth-bypass endpoint exists in prod).
 * - In non-production it is ON by default (so it works immediately for local testing);
 *   set ENABLE_DEV_LOGIN=false to kill-switch it without changing NODE_ENV.
 *
 * NODE_ENV defaults to 'development' when unset, so a forgotten NODE_ENV in a real
 * prod deploy is the only residual risk — set NODE_ENV=production in production.
 */
@Injectable()
export class DevOnlyGuard implements CanActivate {
  constructor(private readonly config: ConfigService) {}

  /** Single source of truth, reused by AuthService as defense-in-depth. */
  static isEnabled(config: ConfigService): boolean {
    const nodeEnv = config.get<string>('NODE_ENV') ?? 'development';
    if (nodeEnv === 'production') return false; // never in prod, no override
    return config.get<string>('ENABLE_DEV_LOGIN') !== 'false'; // on by default in non-prod
  }

  canActivate(_ctx: ExecutionContext): boolean {
    if (!DevOnlyGuard.isEnabled(this.config)) {
      throw new NotFoundException(); // hide the route entirely
    }
    return true;
  }
}
