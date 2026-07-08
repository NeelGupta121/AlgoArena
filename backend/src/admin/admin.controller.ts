import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { Role } from '@prisma/client';
import { AdminService } from './admin.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { RolesGuard } from '../auth/roles.guard';
import { Roles } from '../auth/roles.decorator';
import { CreateTopicDto, UpdateTopicDto } from './dto/topic.dto';
import { CreateLessonDto, UpdateLessonDto } from './dto/lesson.dto';
import { CreateDesignModuleDto, UpdateDesignModuleDto } from './dto/design.dto';
import { CreateProblemDto, UpdateProblemDto } from './dto/problem.dto';
import { UpdateUserRoleDto } from './dto/user.dto';
import { CurrentUser, AuthUser } from '../auth/current-user.decorator';

/**
 * Content authoring API for non-developers. Every route is admin-only:
 * JwtAuthGuard authenticates, RolesGuard enforces @Roles(ADMIN) (class-level),
 * so a non-admin token gets 403 and an anonymous request gets 401.
 */
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.ADMIN)
@Controller('admin')
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  // ----- Topics -----
  @Get('topics')
  listTopics() {
    return this.admin.listTopics();
  }

  @Post('topics')
  createTopic(@Body() dto: CreateTopicDto) {
    return this.admin.createTopic(dto);
  }

  @Patch('topics/:id')
  updateTopic(@Param('id') id: string, @Body() dto: UpdateTopicDto) {
    return this.admin.updateTopic(id, dto);
  }

  @Delete('topics/:id')
  deleteTopic(@Param('id') id: string) {
    return this.admin.deleteTopic(id);
  }

  // ----- Lessons -----
  @Get('lessons')
  listLessons() {
    return this.admin.listLessons();
  }

  @Get('lessons/:id')
  getLesson(@Param('id') id: string) {
    return this.admin.getLesson(id);
  }

  @Post('lessons')
  createLesson(@Body() dto: CreateLessonDto) {
    return this.admin.createLesson(dto);
  }

  @Patch('lessons/:id')
  updateLesson(@Param('id') id: string, @Body() dto: UpdateLessonDto) {
    return this.admin.updateLesson(id, dto);
  }

  @Delete('lessons/:id')
  deleteLesson(@Param('id') id: string) {
    return this.admin.deleteLesson(id);
  }

  // ----- Design modules -----
  @Get('design')
  listDesign() {
    return this.admin.listDesign();
  }

  @Get('design/:id')
  getDesign(@Param('id') id: string) {
    return this.admin.getDesign(id);
  }

  @Post('design')
  createDesign(@Body() dto: CreateDesignModuleDto) {
    return this.admin.createDesign(dto);
  }

  @Patch('design/:id')
  updateDesign(@Param('id') id: string, @Body() dto: UpdateDesignModuleDto) {
    return this.admin.updateDesign(id, dto);
  }

  @Delete('design/:id')
  deleteDesign(@Param('id') id: string) {
    return this.admin.deleteDesign(id);
  }

  // ----- Problems -----
  @Get('problems')
  listProblems() {
    return this.admin.listProblems();
  }

  @Get('problems/:id')
  getProblem(@Param('id') id: string) {
    return this.admin.getProblem(id);
  }

  @Post('problems')
  createProblem(@Body() dto: CreateProblemDto) {
    return this.admin.createProblem(dto);
  }

  @Patch('problems/:id')
  updateProblem(@Param('id') id: string, @Body() dto: UpdateProblemDto) {
    return this.admin.updateProblem(id, dto);
  }

  @Delete('problems/:id')
  deleteProblem(@Param('id') id: string) {
    return this.admin.deleteProblem(id);
  }

  // ----- Users (role management) -----
  @Get('users')
  listUsers() {
    return this.admin.listUsers();
  }

  @Patch('users/:id/role')
  setUserRole(
    @CurrentUser() actor: AuthUser,
    @Param('id') id: string,
    @Body() dto: UpdateUserRoleDto,
  ) {
    return this.admin.setUserRole(actor.userId, id, dto.role);
  }
}
