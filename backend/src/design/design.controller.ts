import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { DesignService } from './design.service';
import { SubmitDesignDto } from './dto/submit-design.dto';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

@UseGuards(JwtAuthGuard)
@Controller('design')
export class DesignController {
  constructor(private readonly design: DesignService) {}

  @Get()
  list(@CurrentUser() user: AuthUser) {
    return this.design.list(user.userId);
  }

  @Get(':slug')
  get(@CurrentUser() user: AuthUser, @Param('slug') slug: string) {
    return this.design.get(user.userId, slug);
  }

  @Post(':slug/submit')
  submit(
    @CurrentUser() user: AuthUser,
    @Param('slug') slug: string,
    @Body() dto: SubmitDesignDto,
  ) {
    return this.design.submit(user.userId, slug, dto.answerJson, dto.rubricScore);
  }
}
