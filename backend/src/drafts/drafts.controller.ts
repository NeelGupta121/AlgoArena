import { Body, Controller, Get, Put, Query, UseGuards } from '@nestjs/common';
import { IsEnum, IsNotEmpty, IsString } from 'class-validator';
import { Language } from '@prisma/client';
import { DraftsService } from './drafts.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

class SaveDraftDto {
  @IsString()
  @IsNotEmpty()
  problemId!: string;

  @IsEnum(Language)
  language!: Language;

  @IsString()
  code!: string;
}

@UseGuards(JwtAuthGuard)
@Controller('drafts')
export class DraftsController {
  constructor(private readonly drafts: DraftsService) {}

  // Returns { code, updatedAt } or null if no server draft exists.
  @Get()
  get(
    @CurrentUser() user: AuthUser,
    @Query('problemId') problemId: string,
    @Query('language') language: Language,
  ) {
    return this.drafts.get(user.userId, problemId, language);
  }

  @Put()
  save(@CurrentUser() user: AuthUser, @Body() dto: SaveDraftDto) {
    return this.drafts.save(user.userId, dto.problemId, dto.language, dto.code);
  }
}
