import { IsInt, IsOptional, IsString, Matches, MaxLength, MinLength } from 'class-validator';

/** kebab-case: lowercase letters/digits, single hyphens between groups. */
export const SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const SLUG_MSG = { message: 'slug must be kebab-case (a-z, 0-9, single hyphens)' };

export class CreateTopicDto {
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug!: string;

  @IsString()
  @MinLength(1)
  @MaxLength(80)
  name!: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  description?: string;

  @IsOptional()
  @IsInt()
  order?: number;
}

export class UpdateTopicDto {
  @IsOptional()
  @IsString()
  @Matches(SLUG_RE, SLUG_MSG)
  slug?: string;

  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  name?: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  description?: string;

  @IsOptional()
  @IsInt()
  order?: number;
}
