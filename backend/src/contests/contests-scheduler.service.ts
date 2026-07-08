import { Injectable, Logger } from '@nestjs/common';
import { Interval } from '@nestjs/schedule';
import { ContestsService } from './contests.service';

/**
 * Drives the contest lifecycle automatically: every 60s it promotes started
 * contests to LIVE and finalizes any whose endsAt has passed (ranks + Glicko-2).
 * This is the "auto-finalize at endsAt" path; the admin finalize endpoint is a
 * manual override.
 */
@Injectable()
export class ContestsScheduler {
  private readonly logger = new Logger(ContestsScheduler.name);

  constructor(private readonly contests: ContestsService) {}

  @Interval('contest-lifecycle', 60_000)
  async tick() {
    try {
      const finalized = await this.contests.finalizeDue();
      if (finalized.length) {
        this.logger.log(`Auto-finalized contests: ${finalized.join(', ')}`);
      }
    } catch (e) {
      this.logger.error(`Contest lifecycle tick failed: ${(e as Error).message}`);
    }
  }
}
