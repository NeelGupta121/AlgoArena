import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class LessonSummary {
  LessonSummary({
    required this.slug,
    required this.title,
    required this.estMinutes,
    required this.completed,
  });

  final String slug;
  final String title;
  final int estMinutes;
  final bool completed;

  factory LessonSummary.fromJson(Map<String, dynamic> j) => LessonSummary(
        slug: j['slug'] as String,
        title: j['title'] as String,
        estMinutes: (j['estMinutes'] as num?)?.toInt() ?? 0,
        completed: j['completed'] as bool? ?? false,
      );
}

class TopicLessons {
  TopicLessons({required this.slug, required this.name, this.description, required this.lessons});

  final String slug;
  final String name;
  final String? description;
  final List<LessonSummary> lessons;

  factory TopicLessons.fromJson(Map<String, dynamic> j) => TopicLessons(
        slug: j['slug'] as String,
        name: j['name'] as String,
        description: j['description'] as String?,
        lessons: ((j['lessons'] as List?) ?? [])
            .map((e) => LessonSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class RelatedProblem {
  RelatedProblem({required this.slug, required this.title, required this.difficulty});

  final String slug;
  final String title;
  final String difficulty;

  factory RelatedProblem.fromJson(Map<String, dynamic> j) => RelatedProblem(
        slug: j['slug'] as String,
        title: j['title'] as String,
        difficulty: j['difficulty'] as String,
      );
}

class LessonDetail {
  LessonDetail({
    required this.slug,
    required this.title,
    required this.contentMarkdown,
    required this.estMinutes,
    required this.topicName,
    required this.completed,
    this.relatedProblems = const [],
  });

  final String slug;
  final String title;
  final String contentMarkdown;
  final int estMinutes;
  final String topicName;
  final bool completed;
  final List<RelatedProblem> relatedProblems;

  factory LessonDetail.fromJson(Map<String, dynamic> j) => LessonDetail(
        slug: j['slug'] as String,
        title: j['title'] as String,
        contentMarkdown: j['contentMarkdown'] as String,
        estMinutes: (j['estMinutes'] as num?)?.toInt() ?? 0,
        topicName: (j['topicName'] ?? '') as String,
        completed: j['completed'] as bool? ?? false,
        relatedProblems: ((j['relatedProblems'] as List?) ?? const [])
            .map((e) => RelatedProblem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class LessonsRepository {
  LessonsRepository(this._dio);
  final Dio _dio;

  Future<List<TopicLessons>> list() async {
    final res = await _dio.get('/lessons');
    return (res.data as List)
        .map((e) => TopicLessons.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<LessonDetail> get(String slug) async {
    final res = await _dio.get('/lessons/$slug');
    return LessonDetail.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> complete(String slug) async {
    await _dio.post('/lessons/$slug/complete');
  }
}

final lessonsRepositoryProvider =
    Provider<LessonsRepository>((ref) => LessonsRepository(ref.read(dioProvider)));

final lessonsProvider =
    FutureProvider<List<TopicLessons>>((ref) => ref.read(lessonsRepositoryProvider).list());

final lessonDetailProvider = FutureProvider.family<LessonDetail, String>(
  (ref, slug) => ref.read(lessonsRepositoryProvider).get(slug),
);
