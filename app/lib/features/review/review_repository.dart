import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class ReviewItem {
  ReviewItem({
    required this.problemId,
    required this.slug,
    required this.title,
    required this.difficulty,
    this.dueAt,
  });

  final String problemId;
  final String slug;
  final String title;
  final String difficulty;
  final DateTime? dueAt;

  factory ReviewItem.fromJson(Map<String, dynamic> j) => ReviewItem(
        problemId: j['problemId'] as String,
        slug: j['slug'] as String,
        title: j['title'] as String,
        difficulty: j['difficulty'] as String,
        dueAt: j['dueAt'] != null ? DateTime.parse(j['dueAt'] as String) : null,
      );
}

class ReviewRepository {
  ReviewRepository(this._dio);
  final Dio _dio;

  Future<List<ReviewItem>> queue() async {
    final res = await _dio.get('/review');
    return (res.data as List)
        .map((e) => ReviewItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// quality: 1=Again, 3=Hard, 4=Good, 5=Easy (SM-2 grade 0-5).
  Future<void> grade(String problemId, int quality) async {
    await _dio.post('/review/$problemId/grade', data: {'quality': quality});
  }
}

final reviewRepositoryProvider =
    Provider<ReviewRepository>((ref) => ReviewRepository(ref.read(dioProvider)));

final reviewQueueProvider =
    FutureProvider<List<ReviewItem>>((ref) => ref.read(reviewRepositoryProvider).queue());
