import { Injectable } from '@nestjs/common';
import { Language } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class DraftsService {
  constructor(private readonly prisma: PrismaService) {}

  get(userId: string, problemId: string, language: Language) {
    return this.prisma.draft.findUnique({
      where: { userId_problemId_language: { userId, problemId, language } },
      select: { code: true, updatedAt: true },
    });
  }

  save(userId: string, problemId: string, language: Language, code: string) {
    return this.prisma.draft.upsert({
      where: { userId_problemId_language: { userId, problemId, language } },
      update: { code },
      create: { userId, problemId, language, code },
      select: { code: true, updatedAt: true },
    });
  }
}
