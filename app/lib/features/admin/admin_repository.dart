import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/auth_controller.dart';

// ============================ Models ============================

class AdminTopic {
  AdminTopic({
    required this.id,
    required this.slug,
    required this.name,
    this.description,
    required this.order,
    required this.lessonCount,
    required this.problemCount,
  });

  final String id;
  final String slug;
  final String name;
  final String? description;
  final int order;
  final int lessonCount;
  final int problemCount;

  factory AdminTopic.fromJson(Map<String, dynamic> j) {
    final count = (j['_count'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AdminTopic(
      id: j['id'] as String,
      slug: j['slug'] as String,
      name: j['name'] as String,
      description: j['description'] as String?,
      order: (j['order'] as num?)?.toInt() ?? 0,
      lessonCount: (count['lessons'] as num?)?.toInt() ?? 0,
      problemCount: (count['problems'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminLessonRow {
  AdminLessonRow({
    required this.id,
    required this.slug,
    required this.title,
    required this.topicName,
    required this.estMinutes,
  });

  final String id;
  final String slug;
  final String title;
  final String topicName;
  final int estMinutes;

  factory AdminLessonRow.fromJson(Map<String, dynamic> j) {
    final topic = (j['topic'] as Map?)?.cast<String, dynamic>();
    return AdminLessonRow(
      id: j['id'] as String,
      slug: j['slug'] as String,
      title: j['title'] as String,
      topicName: (topic?['name'] as String?) ?? '—',
      estMinutes: (j['estMinutes'] as num?)?.toInt() ?? 10,
    );
  }
}

class AdminLessonDetail {
  AdminLessonDetail({
    required this.id,
    required this.slug,
    required this.title,
    required this.contentMarkdown,
    this.topicSlug,
    required this.order,
    required this.estMinutes,
  });

  final String id;
  final String slug;
  final String title;
  final String contentMarkdown;
  final String? topicSlug;
  final int order;
  final int estMinutes;

  factory AdminLessonDetail.fromJson(Map<String, dynamic> j) {
    final topic = (j['topic'] as Map?)?.cast<String, dynamic>();
    return AdminLessonDetail(
      id: j['id'] as String,
      slug: j['slug'] as String,
      title: j['title'] as String,
      contentMarkdown: j['contentMarkdown'] as String,
      topicSlug: topic?['slug'] as String?,
      order: (j['order'] as num?)?.toInt() ?? 0,
      estMinutes: (j['estMinutes'] as num?)?.toInt() ?? 10,
    );
  }
}

class AdminDesignRow {
  AdminDesignRow({
    required this.id,
    required this.slug,
    required this.title,
    required this.type,
    required this.order,
  });

  final String id;
  final String slug;
  final String title;
  final String type; // HLD | LLD | SYSTEM_DESIGN
  final int order;

  factory AdminDesignRow.fromJson(Map<String, dynamic> j) => AdminDesignRow(
        id: j['id'] as String,
        slug: j['slug'] as String,
        title: j['title'] as String,
        type: j['type'] as String,
        order: (j['order'] as num?)?.toInt() ?? 0,
      );
}

class AdminDesignDetail {
  AdminDesignDetail({
    required this.id,
    required this.slug,
    required this.title,
    required this.type,
    required this.contentMarkdown,
    required this.order,
  });

  final String id;
  final String slug;
  final String title;
  final String type;
  final String contentMarkdown;
  final int order;

  factory AdminDesignDetail.fromJson(Map<String, dynamic> j) => AdminDesignDetail(
        id: j['id'] as String,
        slug: j['slug'] as String,
        title: j['title'] as String,
        type: j['type'] as String,
        contentMarkdown: j['contentMarkdown'] as String,
        order: (j['order'] as num?)?.toInt() ?? 0,
      );
}

class AdminProblemRow {
  AdminProblemRow({
    required this.id,
    required this.slug,
    required this.title,
    required this.difficulty,
    required this.isPublished,
    this.topicName,
    required this.testCaseCount,
  });

  final String id;
  final String slug;
  final String title;
  final String difficulty;
  final bool isPublished;
  final String? topicName;
  final int testCaseCount;

  factory AdminProblemRow.fromJson(Map<String, dynamic> j) {
    final topic = (j['topic'] as Map?)?.cast<String, dynamic>();
    final count = (j['_count'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AdminProblemRow(
      id: j['id'] as String,
      slug: j['slug'] as String,
      title: j['title'] as String,
      difficulty: j['difficulty'] as String,
      isPublished: j['isPublished'] as bool? ?? false,
      topicName: topic?['name'] as String?,
      testCaseCount: (count['testCases'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminTestCase {
  AdminTestCase({
    required this.input,
    required this.expectedOutput,
    required this.isSample,
  });

  final String input;
  final String expectedOutput;
  final bool isSample;

  factory AdminTestCase.fromJson(Map<String, dynamic> j) => AdminTestCase(
        input: (j['input'] as String?) ?? '',
        expectedOutput: (j['expectedOutput'] as String?) ?? '',
        isSample: j['isSample'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() =>
      {'input': input, 'expectedOutput': expectedOutput, 'isSample': isSample};
}

class AdminCodeTemplate {
  AdminCodeTemplate({required this.language, required this.template});

  final String language; // PYTHON | JAVA | CPP | JAVASCRIPT | GO
  final String template;

  factory AdminCodeTemplate.fromJson(Map<String, dynamic> j) => AdminCodeTemplate(
        language: j['language'] as String,
        template: (j['template'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {'language': language, 'template': template};
}

class AdminProblemDetail {
  AdminProblemDetail({
    required this.id,
    required this.slug,
    required this.title,
    required this.difficulty,
    this.topicSlug,
    required this.statementMarkdown,
    this.constraints,
    required this.timeLimitMs,
    required this.memoryLimitKb,
    required this.isPublished,
    required this.tags,
    required this.testCases,
    required this.codeTemplates,
  });

  final String id;
  final String slug;
  final String title;
  final String difficulty;
  final String? topicSlug;
  final String statementMarkdown;
  final String? constraints;
  final int timeLimitMs;
  final int memoryLimitKb;
  final bool isPublished;
  final List<String> tags;
  final List<AdminTestCase> testCases;
  final List<AdminCodeTemplate> codeTemplates;

  factory AdminProblemDetail.fromJson(Map<String, dynamic> j) {
    final topic = (j['topic'] as Map?)?.cast<String, dynamic>();
    return AdminProblemDetail(
      id: j['id'] as String,
      slug: j['slug'] as String,
      title: j['title'] as String,
      difficulty: j['difficulty'] as String,
      topicSlug: topic?['slug'] as String?,
      statementMarkdown: j['statementMarkdown'] as String,
      constraints: j['constraints'] as String?,
      timeLimitMs: (j['timeLimitMs'] as num?)?.toInt() ?? 2000,
      memoryLimitKb: (j['memoryLimitKb'] as num?)?.toInt() ?? 262144,
      isPublished: j['isPublished'] as bool? ?? false,
      tags: ((j['tags'] as List?) ?? [])
          .map((t) => (t as Map)['name'] as String)
          .toList(),
      testCases: ((j['testCases'] as List?) ?? [])
          .map((t) => AdminTestCase.fromJson((t as Map).cast<String, dynamic>()))
          .toList(),
      codeTemplates: ((j['codeTemplates'] as List?) ?? [])
          .map((t) => AdminCodeTemplate.fromJson((t as Map).cast<String, dynamic>()))
          .toList(),
    );
  }
}

class AdminUser {
  AdminUser({
    required this.id,
    required this.email,
    required this.handle,
    required this.name,
    required this.role,
  });

  final String id;
  final String email;
  final String handle;
  final String name;
  final String role; // 'USER' | 'ADMIN'

  bool get isAdmin => role == 'ADMIN';

  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: j['id'] as String,
        email: j['email'] as String,
        handle: j['handle'] as String,
        name: j['name'] as String,
        role: j['role'] as String,
      );
}

// ========================== Repository ==========================

class AdminRepository {
  AdminRepository(this._dio);
  final Dio _dio;

  // ----- Topics -----
  Future<List<AdminTopic>> listTopics() async {
    final res = await _dio.get('/admin/topics');
    return (res.data as List)
        .map((e) => AdminTopic.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> createTopic(Map<String, dynamic> body) async =>
      _dio.post('/admin/topics', data: body);
  Future<void> updateTopic(String id, Map<String, dynamic> body) async =>
      _dio.patch('/admin/topics/$id', data: body);
  Future<void> deleteTopic(String id) async => _dio.delete('/admin/topics/$id');

  // ----- Lessons -----
  Future<List<AdminLessonRow>> listLessons() async {
    final res = await _dio.get('/admin/lessons');
    return (res.data as List)
        .map((e) => AdminLessonRow.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<AdminLessonDetail> getLesson(String id) async {
    final res = await _dio.get('/admin/lessons/$id');
    return AdminLessonDetail.fromJson((res.data as Map).cast<String, dynamic>());
  }

  Future<void> createLesson(Map<String, dynamic> body) async =>
      _dio.post('/admin/lessons', data: body);
  Future<void> updateLesson(String id, Map<String, dynamic> body) async =>
      _dio.patch('/admin/lessons/$id', data: body);
  Future<void> deleteLesson(String id) async => _dio.delete('/admin/lessons/$id');

  // ----- Design modules -----
  Future<List<AdminDesignRow>> listDesign() async {
    final res = await _dio.get('/admin/design');
    return (res.data as List)
        .map((e) => AdminDesignRow.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> createDesign(Map<String, dynamic> body) async =>
      _dio.post('/admin/design', data: body);
  Future<void> updateDesign(String id, Map<String, dynamic> body) async =>
      _dio.patch('/admin/design/$id', data: body);
  Future<void> deleteDesign(String id) async => _dio.delete('/admin/design/$id');

  Future<AdminDesignDetail> getDesign(String id) async {
    final res = await _dio.get('/admin/design/$id');
    return AdminDesignDetail.fromJson((res.data as Map).cast<String, dynamic>());
  }

  // ----- Problems -----
  Future<List<AdminProblemRow>> listProblems() async {
    final res = await _dio.get('/admin/problems');
    return (res.data as List)
        .map((e) => AdminProblemRow.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<AdminProblemDetail> getProblem(String id) async {
    final res = await _dio.get('/admin/problems/$id');
    return AdminProblemDetail.fromJson((res.data as Map).cast<String, dynamic>());
  }

  Future<void> createProblem(Map<String, dynamic> body) async =>
      _dio.post('/admin/problems', data: body);
  Future<void> updateProblem(String id, Map<String, dynamic> body) async =>
      _dio.patch('/admin/problems/$id', data: body);
  Future<void> deleteProblem(String id) async => _dio.delete('/admin/problems/$id');

  // ----- Users -----
  Future<List<AdminUser>> listUsers() async {
    final res = await _dio.get('/admin/users');
    return (res.data as List)
        .map((e) => AdminUser.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> setUserRole(String id, String role) async =>
      _dio.patch('/admin/users/$id/role', data: {'role': role});
}

// =========================== Providers ==========================

final adminRepositoryProvider =
    Provider<AdminRepository>((ref) => AdminRepository(ref.read(dioProvider)));

/// True when the signed-in user has the ADMIN role. Drives whether the
/// authoring entry point is shown at all (defense in depth on top of the
/// server's RolesGuard).
final isAdminProvider = Provider<bool>((ref) {
  final user = ref.watch(authControllerProvider).valueOrNull;
  return user?.isAdmin ?? false;
});

final adminTopicsProvider =
    FutureProvider<List<AdminTopic>>((ref) => ref.read(adminRepositoryProvider).listTopics());

final adminLessonsProvider = FutureProvider<List<AdminLessonRow>>(
    (ref) => ref.read(adminRepositoryProvider).listLessons());

final adminLessonDetailProvider = FutureProvider.family<AdminLessonDetail, String>(
    (ref, id) => ref.read(adminRepositoryProvider).getLesson(id));

final adminDesignProvider = FutureProvider<List<AdminDesignRow>>(
    (ref) => ref.read(adminRepositoryProvider).listDesign());

final adminDesignDetailProvider = FutureProvider.family<AdminDesignDetail, String>(
    (ref, id) => ref.read(adminRepositoryProvider).getDesign(id));

final adminProblemsProvider = FutureProvider<List<AdminProblemRow>>(
    (ref) => ref.read(adminRepositoryProvider).listProblems());

final adminProblemDetailProvider = FutureProvider.family<AdminProblemDetail, String>(
    (ref, id) => ref.read(adminRepositoryProvider).getProblem(id));

final adminUsersProvider = FutureProvider<List<AdminUser>>(
    (ref) => ref.read(adminRepositoryProvider).listUsers());

/// Extracts a human-readable message from a failed request. NestJS sends
/// `{ message: string | string[] }` on 4xx (ValidationPipe returns an array of
/// field errors; exceptions return a string), so unwrap both shapes.
String adminErrorMessage(Object e) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      if (m is List) return m.join('\n');
      return m.toString();
    }
    return e.message ?? 'Request failed';
  }
  return e.toString();
}

final _slugRe = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');

/// Shared kebab-case slug validator for editor forms (mirrors the server SLUG_RE).
String? slugValidator(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Required';
  if (!_slugRe.hasMatch(s)) return 'Kebab-case only (a-z, 0-9, single hyphens)';
  return null;
}
