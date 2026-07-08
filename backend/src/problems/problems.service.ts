import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class ProblemsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Browse published problems (lightweight list). */
  list(topicSlug?: string) {
    return this.prisma.problem.findMany({
      where: {
        isPublished: true,
        ...(topicSlug ? { topic: { slug: topicSlug } } : {}),
      },
      select: {
        id: true,
        slug: true,
        title: true,
        difficulty: true,
        topic: { select: { slug: true, name: true } },
        tags: { select: { name: true } },
      },
      orderBy: [{ difficulty: 'asc' }, { title: 'asc' }],
    });
  }

  /** Full problem detail incl. sample test cases + code templates (no hidden tests). */
  async getBySlug(slug: string) {
    const problem = await this.prisma.problem.findUnique({
      where: { slug },
      include: {
        topic: { select: { slug: true, name: true } },
        tags: { select: { name: true } },
        codeTemplates: { select: { language: true, template: true } },
        testCases: {
          where: { isSample: true },
          select: { input: true, expectedOutput: true, ordinal: true },
          orderBy: { ordinal: 'asc' },
        },
      },
    });
    if (!problem || !problem.isPublished) {
      throw new NotFoundException(`Problem '${slug}' not found`);
    }
    return problem;
  }
}
