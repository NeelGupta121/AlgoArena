import { IsInt, IsOptional, IsString, Matches, Min, MinLength } from 'class-validator';
import { SLUG_RE } from './topic.dto';

const SLUG_MSG = { message: 'slug must be kebab-case (a-z, 0-9, single hyphens)' };

export class CreateLessonDto {
  /** The parent topic, referenced by its slug (must already exist). */
  @IsString()
  topicSlug!: string;

  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug!: string;

  @IsString()
  @MinLength(1)
  title!: string;

  @IsString()
  @MinLength(1)
  contentMarkdown!: string;

  @IsOptional()
  @IsInt()
  order?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  estMinutes?: number;
}

export class UpdateLessonDto {
  @IsOptional()
  @IsString()
  topicSlug?: string;

  @IsOptional()
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  title?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  contentMarkdown?: string;

  @IsOptional()
  @IsInt()
  order?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  estMinutes?: number;
}
