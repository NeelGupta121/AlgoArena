import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class ProblemSummary {
  ProblemSummary({
    required this.slug,
    required this.title,
    required this.difficulty,
    this.topic,
  });

  final String slug;
  final String title;
  final String difficulty;
  final String? topic;

  factory ProblemSummary.fromJson(Map<String, dynamic> json) => ProblemSummary(
        slug: json['slug'] as String,
        title: json['title'] as String,
        difficulty: json['difficulty'] as String,
        topic: (json['topic'] as Map<String, dynamic>?)?['name'] as String?,
      );
}

class ProblemsRepository {
  ProblemsRepository(this._dio);
  final Dio _dio;

  Future<List<ProblemSummary>> list({String? topic}) async {
    final res = await _dio.get(
      '/problems',
      queryParameters: topic != null ? {'topic': topic} : null,
    );
    return (res.data as List)
        .map((e) => ProblemSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final problemsRepositoryProvider =
    Provider<ProblemsRepository>((ref) => ProblemsRepository(ref.read(dioProvider)));

final problemsProvider = FutureProvider<List<ProblemSummary>>(
  (ref) => ref.read(problemsRepositoryProvider).list(),
);
