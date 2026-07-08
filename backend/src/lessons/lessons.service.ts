import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class LessonsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Topics (with lessons) annotated with the user's completion state. */
  async list(userId: string) {
    const topics = await this.prisma.topic.findMany({
      orderBy: { order: 'asc' },
      include: { lessons: { orderBy: { order: 'asc' } } },
    });
    const done = await this.prisma.lessonProgress.findMany({
      where: { userId, completedAt: { not: null } },
      select: { lessonId: true },
    });
    const completed = new Set(done.map((d) => d.lessonId));

    return topics
      .filter((t) => t.lessons.length > 0)
      .map((t) => ({
        slug: t.slug,
        name: t.name,
        description: t.description,
        lessons: t.lessons.map((l) => ({
          slug: l.slug,
          title: l.title,
          estMinutes: l.estMinutes,
          completed: completed.has(l.id),
        })),
      }));
  }

  async get(userId: string, slug: string) {
    const lesson = await this.prisma.lesson.findUnique({
      where: { slug },
      include: { topic: { select: { name: true } } },
    });
    if (!lesson) throw new NotFoundException('Lesson not found');

    const progress = await this.prisma.lessonProgress.findUnique({
      where: { userId_lessonId: { userId, lessonId: lesson.id } },
    });

    // Related practice: published problems in the same topic as this lesson.
    const relatedProblems = await this.prisma.problem.findMany({
      where: { topicId: lesson.topicId, isPublished: true },
      orderBy: [{ difficulty: 'asc' }, { title: 'asc' }],
      select: { slug: true, title: true, difficulty: true },
    });

    return {
      slug: lesson.slug,
      title: lesson.title,
      contentMarkdown: lesson.contentMarkdown,
      estMinutes: lesson.estMinutes,
      topicName: lesson.topic.name,
      completed: !!progress?.completedAt,
      relatedProblems,
    };
  }

  async complete(userId: string, slug: string) {
    const lesson = await this.prisma.lesson.findUnique({
      where: { slug },
      select: { id: true },
    });
    if (!lesson) throw new NotFoundException('Lesson not found');

    await this.prisma.lessonProgress.upsert({
      where: { userId_lessonId: { userId, lessonId: lesson.id } },
      update: { completedAt: new Date() },
      create: { userId, lessonId: lesson.id, completedAt: new Date() },
    });
    return { completed: true };
  }
}
