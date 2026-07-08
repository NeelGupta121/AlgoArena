import { Controller, Get, Param, Query } from '@nestjs/common';
import { ProblemsService } from './problems.service';

@Controller('problems')
export class ProblemsController {
  constructor(private readonly problems: ProblemsService) {}

  @Get()
  list(@Query('topic') topic?: string) {
    return this.problems.list(topic);
  }

  @Get(':slug')
  get(@Param('slug') slug: string) {
    return this.problems.getBySlug(slug);
  }
}
