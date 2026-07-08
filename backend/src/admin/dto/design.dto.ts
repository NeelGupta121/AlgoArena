import { IsEnum, IsInt, IsOptional, IsString, Matches, MinLength } from 'class-validator';
import { DesignType } from '@prisma/client';
import { SLUG_RE } from './topic.dto';

const SLUG_MSG = { message: 'slug must be kebab-case (a-z, 0-9, single hyphens)' };

export class CreateDesignModuleDto {
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug!: string;

  @IsString()
  @MinLength(1)
  title!: string;

  @IsEnum(DesignType)
  type!: DesignType;

  @IsString()
  @MinLength(1)
  contentMarkdown!: string;

  @IsOptional()
  @IsInt()
  order?: number;
}

export class UpdateDesignModuleDto {
  @IsOptional()
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  title?: string;

  @IsOptional()
  @IsEnum(DesignType)
  type?: DesignType;

  @IsOptional()
  @IsString()
  @MinLength(1)
  contentMarkdown?: string;

  @IsOptional()
  @IsInt()
  order?: number;
}
