import { IsEnum, IsInt, IsNotEmpty, IsOptional, IsString } from 'class-validator';
import { Language } from '@prisma/client';

export class CreateSubmissionDto {
  @IsString()
  @IsNotEmpty()
  problemId!: string;

  @IsEnum(Language)
  language!: Language;

  @IsString()
  @IsNotEmpty()
  sourceCode!: string;

  // Client's UTC offset in minutes EAST of UTC (Dart's DateTime.timeZoneOffset.inMinutes;
  // e.g. IST = +330). Used to compute the daily-streak day boundary in the user's zone.
  @IsOptional()
  @IsInt()
  tzOffsetMinutes?: number;
}
