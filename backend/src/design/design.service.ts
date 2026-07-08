import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class DesignService {
  constructor(private readonly prisma: PrismaService) {}

  /** All design modules, annotated with the user's attempt count + best self-score. */
  async list(userId: string) {
    const modules = await this.prisma.designModule.findMany({
      orderBy: { order: 'asc' },
      select: { id: true, slug: true, title: true, type: true },
    });
    const subs = await this.prisma.designSubmission.findMany({
      where: { userId },
      select: { moduleId: true, rubricScore: true },
    });

    const stats = new Map<string, { attempts: number; bestScore: number | null }>();
    for (const s of subs) {
      const cur = stats.get(s.moduleId) ?? { attempts: 0, bestScore: null };
      cur.attempts += 1;
      if (s.rubricScore != null) {
        cur.bestScore =
          cur.bestScore == null ? s.rubricScore : Math.max(cur.bestScore, s.rubricScore);
      }
      stats.set(s.moduleId, cur);
    }

    return modules.map((m) => {
      const st = stats.get(m.id);
      return {
        slug: m.slug,
        title: m.title,
        type: m.type,
        attempts: st?.attempts ?? 0,
        bestScore: st?.bestScore ?? null,
      };
    });
  }

  /** A module's briefing plus the user's most recent submission (if any). */
  async get(userId: string, slug: string) {
    const mod = await this.prisma.designModule.findUnique({ where: { slug } });
    if (!mod) throw new NotFoundException('Design module not found');

    const latest = await this.prisma.designSubmission.findFirst({
      where: { userId, moduleId: mod.id },
      orderBy: { createdAt: 'desc' },
      select: { answerJson: true, rubricScore: true, createdAt: true },
    });

    return {
      slug: mod.slug,
      title: mod.title,
      type: mod.type,
      contentMarkdown: mod.contentMarkdown,
      latestSubmission: latest ?? null,
    };
  }

  /**
   * Record a design attempt. DesignSubmission is an append-only log (no unique
   * per user+module), so each submit is a new row — the UI shows the latest.
   */
  async submit(
    userId: string,
    slug: string,
    answerJson: Record<string, unknown>,
    rubricScore?: number,
  ) {
    const mod = await this.prisma.designModule.findUnique({
      where: { slug },
      select: { id: true },
    });
    if (!mod) throw new NotFoundException('Design module not found');

    return this.prisma.designSubmission.create({
      data: {
        userId,
        moduleId: mod.id,
        answerJson: answerJson as Prisma.InputJsonValue,
        rubricScore: rubricScore ?? null,
      },
      select: { id: true, rubricScore: true, createdAt: true },
    });
  }
}
