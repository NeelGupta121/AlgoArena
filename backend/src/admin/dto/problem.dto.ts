import { Type } from 'class-transformer';
import {
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Matches,
  Min,
  MinLength,
  ValidateNested,
} from 'class-validator';
import { Difficulty, Language } from '@prisma/client';
import { SLUG_RE } from './topic.dto';

const SLUG_MSG = { message: 'slug must be kebab-case (a-z, 0-9, single hyphens)' };

export class TestCaseDto {
  @IsString()
  input!: string;

  @IsString()
  expectedOutput!: string;

  /** Sample cases are shown to the user (Run); non-sample are hidden (Submit). */
  @IsOptional()
  @IsBoolean()
  isSample?: boolean;

  @IsOptional()
  @IsInt()
  ordinal?: number;
}

export class CodeTemplateDto {
  @IsEnum(Language)
  language!: Language;

  @IsString()
  template!: string;
}

export class CreateProblemDto {
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug!: string;

  @IsString()
  @MinLength(1)
  title!: string;

  @IsEnum(Difficulty)
  difficulty!: Difficulty;

  /** Optional parent topic, by slug. Empty/omitted leaves the problem uncategorized. */
  @IsOptional()
  @IsString()
  topicSlug?: string;

  @IsString()
  @MinLength(1)
  statementMarkdown!: string;

  @IsOptional()
  @IsString()
  constraints?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  timeLimitMs?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  memoryLimitKb?: number;

  @IsOptional()
  @IsBoolean()
  isPublished?: boolean;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  tags?: string[];

  // At least one test case is required so a submission can be judged.
  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => TestCaseDto)
  testCases!: TestCaseDto[];

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CodeTemplateDto)
  codeTemplates?: CodeTemplateDto[];
}

/**
 * All fields optional. When `tags`, `testCases`, or `codeTemplates` are present they
 * REPLACE the existing children wholesale (delete-and-recreate); when omitted they
 * are left untouched. Pass `topicSlug: ""` to clear the topic.
 */
export class UpdateProblemDto {
  @IsOptional()
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  title?: string;

  @IsOptional()
  @IsEnum(Difficulty)
  difficulty?: Difficulty;

  @IsOptional()
  @IsString()
  topicSlug?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  statementMarkdown?: string;

  @IsOptional()
  @IsString()
  constraints?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  timeLimitMs?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  memoryLimitKb?: number;

  @IsOptional()
  @IsBoolean()
  isPublished?: boolean;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  tags?: string[];

  @IsOptional()
  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => TestCaseDto)
  testCases?: TestCaseDto[];

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CodeTemplateDto)
  codeTemplates?: CodeTemplateDto[];
}
