import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, Role } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateTopicDto, UpdateTopicDto } from './dto/topic.dto';
import { CreateLessonDto, UpdateLessonDto } from './dto/lesson.dto';
import { CreateDesignModuleDto, UpdateDesignModuleDto } from './dto/design.dto';
import { CreateProblemDto, UpdateProblemDto, TestCaseDto } from './dto/problem.dto';

/**
 * Admin authoring service — the write-side counterpart of the read-only public
 * content APIs (lessons / problems / design). All methods here are reached only
 * through AdminController, which is gated to Role.ADMIN.
 */
@Injectable()
export class AdminService {
  constructor(private readonly prisma: PrismaService) {}

  // ------------------------------------------------------------------ Topics

  listTopics() {
    return this.prisma.topic.findMany({
      orderBy: { order: 'asc' },
      select: {
        id: true,
        slug: true,
        name: true,
        description: true,
        order: true,
        _count: { select: { lessons: true, problems: true } },
      },
    });
  }

  createTopic(dto: CreateTopicDto) {
    return this.guard(() =>
      this.prisma.topic.create({
        data: {
          slug: dto.slug,
          name: dto.name,
          description: dto.description ?? null,
          order: dto.order ?? 0,
        },
        select: { id: true, slug: true },
      }),
    );
  }

  updateTopic(id: string, dto: UpdateTopicDto) {
    return this.guard(() =>
      this.prisma.topic.update({
        where: { id },
        data: {
          ...(dto.slug !== undefined ? { slug: dto.slug } : {}),
          ...(dto.name !== undefined ? { name: dto.name } : {}),
          ...(dto.description !== undefined ? { description: dto.description } : {}),
          ...(dto.order !== undefined ? { order: dto.order } : {}),
        },
        select: { id: true, slug: true },
      }),
    );
  }

  /** Refuses to delete a topic that still owns lessons/problems (avoids a cascade wipe). */
  async deleteTopic(id: string) {
    const topic = await this.prisma.topic.findUnique({
      where: { id },
      select: { _count: { select: { lessons: true, problems: true } } },
    });
    if (!topic) throw new NotFoundException('Topic not found');
    if (topic._count.lessons > 0 || topic._count.problems > 0) {
      throw new BadRequestException(
        'Topic still has lessons or problems — reassign or delete them first',
      );
    }
    await this.prisma.topic.delete({ where: { id } });
    return { deleted: true };
  }

  // ----------------------------------------------------------------- Lessons

  listLessons() {
    return this.prisma.lesson.findMany({
      orderBy: [{ topic: { order: 'asc' } }, { order: 'asc' }],
      select: {
        id: true,
        slug: true,
        title: true,
        order: true,
        estMinutes: true,
        topic: { select: { slug: true, name: true } },
      },
    });
  }

  async getLesson(id: string) {
    const lesson = await this.prisma.lesson.findUnique({
      where: { id },
      select: {
        id: true,
        slug: true,
        title: true,
        contentMarkdown: true,
        order: true,
        estMinutes: true,
        topic: { select: { slug: true, name: true } },
      },
    });
    if (!lesson) throw new NotFoundException('Lesson not found');
    return lesson;
  }

  async createLesson(dto: CreateLessonDto) {
    const topicId = await this.requireTopicId(dto.topicSlug);
    return this.guard(() =>
      this.prisma.lesson.create({
        data: {
          topicId,
          slug: dto.slug,
          title: dto.title,
          contentMarkdown: dto.contentMarkdown,
          order: dto.order ?? 0,
          estMinutes: dto.estMinutes ?? 10,
        },
        select: { id: true, slug: true },
      }),
    );
  }

  async updateLesson(id: string, dto: UpdateLessonDto) {
    const data: Prisma.LessonUpdateInput = {};
    if (dto.slug !== undefined) data.slug = dto.slug;
    if (dto.title !== undefined) data.title = dto.title;
    if (dto.contentMarkdown !== undefined) data.contentMarkdown = dto.contentMarkdown;
    if (dto.order !== undefined) data.order = dto.order;
    if (dto.estMinutes !== undefined) data.estMinutes = dto.estMinutes;
    if (dto.topicSlug !== undefined) {
      data.topic = { connect: { id: await this.requireTopicId(dto.topicSlug) } };
    }
    return this.guard(() =>
      this.prisma.lesson.update({ where: { id }, data, select: { id: true, slug: true } }),
    );
  }

  async deleteLesson(id: string) {
    await this.guard(() => this.prisma.lesson.delete({ where: { id } }));
    return { deleted: true };
  }

  // ----------------------------------------------------------- Design modules

  listDesign() {
    return this.prisma.designModule.findMany({
      orderBy: { order: 'asc' },
      select: { id: true, slug: true, title: true, type: true, order: true },
    });
  }

  async getDesign(id: string) {
    const mod = await this.prisma.designModule.findUnique({ where: { id } });
    if (!mod) throw new NotFoundException('Design module not found');
    return mod;
  }

  createDesign(dto: CreateDesignModuleDto) {
    return this.guard(() =>
      this.prisma.designModule.create({
        data: {
          slug: dto.slug,
          title: dto.title,
          type: dto.type,
          contentMarkdown: dto.contentMarkdown,
          order: dto.order ?? 0,
        },
        select: { id: true, slug: true },
      }),
    );
  }

  updateDesign(id: string, dto: UpdateDesignModuleDto) {
    return this.guard(() =>
      this.prisma.designModule.update({
        where: { id },
        data: {
          ...(dto.slug !== undefined ? { slug: dto.slug } : {}),
          ...(dto.title !== undefined ? { title: dto.title } : {}),
          ...(dto.type !== undefined ? { type: dto.type } : {}),
          ...(dto.contentMarkdown !== undefined
            ? { contentMarkdown: dto.contentMarkdown }
            : {}),
          ...(dto.order !== undefined ? { order: dto.order } : {}),
        },
        select: { id: true, slug: true },
      }),
    );
  }

  async deleteDesign(id: string) {
    await this.guard(() => this.prisma.designModule.delete({ where: { id } }));
    return { deleted: true };
  }

  // ---------------------------------------------------------------- Problems

  /** Admin list — includes UNPUBLISHED drafts (unlike the public /problems). */
  listProblems() {
    return this.prisma.problem.findMany({
      orderBy: [{ isPublished: 'asc' }, { createdAt: 'desc' }],
      select: {
        id: true,
        slug: true,
        title: true,
        difficulty: true,
        isPublished: true,
        topic: { select: { slug: true, name: true } },
        _count: { select: { testCases: true } },
      },
    });
  }

  /** Full problem for editing — includes HIDDEN test cases, templates, and tags. */
  async getProblem(id: string) {
    const problem = await this.prisma.problem.findUnique({
      where: { id },
      include: {
        topic: { select: { slug: true, name: true } },
        tags: { select: { name: true } },
        testCases: { orderBy: { ordinal: 'asc' } },
        codeTemplates: { orderBy: { language: 'asc' } },
      },
    });
    if (!problem) throw new NotFoundException('Problem not found');
    return problem;
  }

  async createProblem(dto: CreateProblemDto) {
    const topicId = dto.topicSlug ? await this.requireTopicId(dto.topicSlug) : null;
    return this.guard(() =>
      this.prisma.problem.create({
        data: {
          slug: dto.slug,
          title: dto.title,
          difficulty: dto.difficulty,
          statementMarkdown: dto.statementMarkdown,
          constraints: dto.constraints ?? null,
          ...(dto.timeLimitMs !== undefined ? { timeLimitMs: dto.timeLimitMs } : {}),
          ...(dto.memoryLimitKb !== undefined ? { memoryLimitKb: dto.memoryLimitKb } : {}),
          isPublished: dto.isPublished ?? false,
          ...(topicId ? { topic: { connect: { id: topicId } } } : {}),
          ...(dto.tags?.length
            ? {
                tags: {
                  connectOrCreate: dto.tags.map((name) => ({
                    where: { name },
                    create: { name },
                  })),
                },
              }
            : {}),
          testCases: { create: this.testCaseRows(dto.testCases) },
          ...(dto.codeTemplates?.length
            ? {
                codeTemplates: {
                  create: dto.codeTemplates.map((c) => ({
                    language: c.language,
                    template: c.template,
                  })),
                },
              }
            : {}),
        },
        select: { id: true, slug: true },
      }),
    );
  }

  async updateProblem(id: string, dto: UpdateProblemDto) {
    const existing = await this.prisma.problem.findUnique({
      where: { id },
      select: { id: true },
    });
    if (!existing) throw new NotFoundException('Problem not found');

    const data: Prisma.ProblemUpdateInput = {};
    if (dto.slug !== undefined) data.slug = dto.slug;
    if (dto.title !== undefined) data.title = dto.title;
    if (dto.difficulty !== undefined) data.difficulty = dto.difficulty;
    if (dto.statementMarkdown !== undefined) data.statementMarkdown = dto.statementMarkdown;
    if (dto.constraints !== undefined) data.constraints = dto.constraints;
    if (dto.timeLimitMs !== undefined) data.timeLimitMs = dto.timeLimitMs;
    if (dto.memoryLimitKb !== undefined) data.memoryLimitKb = dto.memoryLimitKb;
    if (dto.isPublished !== undefined) data.isPublished = dto.isPublished;
    if (dto.topicSlug !== undefined) {
      const tid = dto.topicSlug ? await this.requireTopicId(dto.topicSlug) : null;
      data.topic = tid ? { connect: { id: tid } } : { disconnect: true };
    }
    if (dto.tags !== undefined) {
      data.tags = {
        set: [],
        connectOrCreate: dto.tags.map((name) => ({ where: { name }, create: { name } })),
      };
    }

    return this.guard(() =>
      this.prisma.$transaction(async (tx) => {
        if (dto.testCases !== undefined) {
          await tx.testCase.deleteMany({ where: { problemId: id } });
          await tx.testCase.createMany({
            data: this.testCaseRows(dto.testCases).map((t) => ({ ...t, problemId: id })),
          });
        }
        if (dto.codeTemplates !== undefined) {
          await tx.codeTemplate.deleteMany({ where: { problemId: id } });
          if (dto.codeTemplates.length) {
            await tx.codeTemplate.createMany({
              data: dto.codeTemplates.map((c) => ({
                problemId: id,
                language: c.language,
                template: c.template,
              })),
            });
          }
        }
        await tx.problem.update({ where: { id }, data });
        return { id, updated: true };
      }),
    );
  }

  async deleteProblem(id: string) {
    await this.guard(() => this.prisma.problem.delete({ where: { id } }));
    return { deleted: true };
  }

  // ------------------------------------------------------------------- Users

  /** All users, ADMINs first, for the role-management screen. */
  listUsers() {
    return this.prisma.user.findMany({
      orderBy: [{ role: 'desc' }, { createdAt: 'asc' }],
      select: { id: true, email: true, handle: true, name: true, role: true },
    });
  }

  /**
   * Promote/demote a user. Guards against self-lockout: you cannot change your
   * own role, and the last remaining ADMIN cannot be demoted.
   */
  async setUserRole(actorId: string, targetId: string, role: Role) {
    if (actorId === targetId) {
      throw new BadRequestException('You cannot change your own role');
    }
    const target = await this.prisma.user.findUnique({
      where: { id: targetId },
      select: { id: true, role: true },
    });
    if (!target) throw new NotFoundException('User not found');

    if (target.role === Role.ADMIN && role !== Role.ADMIN) {
      const admins = await this.prisma.user.count({ where: { role: Role.ADMIN } });
      if (admins <= 1) {
        throw new BadRequestException('Cannot demote the last remaining admin');
      }
    }

    return this.prisma.user.update({
      where: { id: targetId },
      data: { role },
      select: { id: true, role: true },
    });
  }

  // ------------------------------------------------------------------ Helpers

  /** Normalize test-case rows: default isSample=false, ordinal to array position. */
  private testCaseRows(cases: TestCaseDto[]) {
    return cases.map((t, i) => ({
      input: t.input,
      expectedOutput: t.expectedOutput,
      isSample: t.isSample ?? false,
      ordinal: t.ordinal ?? i,
    }));
  }

  private async requireTopicId(topicSlug: string): Promise<string> {
    const topic = await this.prisma.topic.findUnique({
      where: { slug: topicSlug },
      select: { id: true },
    });
    if (!topic) throw new BadRequestException(`Unknown topic slug '${topicSlug}'`);
    return topic.id;
  }

  /** Maps Prisma unique-constraint / not-found errors to clean HTTP errors. */
  private async guard<T>(op: () => Promise<T>): Promise<T> {
    try {
      return await op();
    } catch (e) {
      if (e instanceof Prisma.PrismaClientKnownRequestError) {
        if (e.code === 'P2002') {
          const target = (e.meta?.target as string[] | undefined)?.join(', ') ?? 'field';
          throw new ConflictException(`A record with that ${target} already exists`);
        }
        if (e.code === 'P2025') throw new NotFoundException('Record not found');
      }
      throw e;
    }
  }
}
