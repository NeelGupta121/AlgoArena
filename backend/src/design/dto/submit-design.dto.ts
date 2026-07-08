import { IsObject, IsOptional, IsNumber, Min, Max } from 'class-validator';

export class SubmitDesignDto {
  // Free-form structured answer, keyed by section
  // (e.g. { requirements, api, dataModel, architecture, scaling, tradeoffs }).
  @IsObject()
  answerJson!: Record<string, unknown>;

  // Optional self-assessment rubric score, 0..100.
  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(100)
  rubricScore?: number;
}
