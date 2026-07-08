import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class SolvedProblem {
  SolvedProblem({required this.slug, required this.title, required this.difficulty, this.solvedAt});
  final String slug;
  final String title;
  final String difficulty;
  final DateTime? solvedAt;

  factory SolvedProblem.fromJson(Map<String, dynamic> j) => SolvedProblem(
        slug: j['slug'] as String,
        title: j['title'] as String,
        difficulty: j['difficulty'] as String,
        solvedAt: j['solvedAt'] != null ? DateTime.parse(j['solvedAt'] as String) : null,
      );
}

class Profile {
  Profile({
    required this.name,
    required this.handle,
    this.avatarUrl,
    required this.streakCount,
    required this.rating,
    this.rank,
    required this.solvedCount,
    required this.solved,
  });

  final String name;
  final String handle;
  final String? avatarUrl;
  final int streakCount;
  final int rating;
  final int? rank;
  final int solvedCount;
  final List<SolvedProblem> solved;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        name: (j['name'] ?? '') as String,
        handle: (j['handle'] ?? '') as String,
        avatarUrl: j['avatarUrl'] as String?,
        streakCount: (j['streakCount'] as num?)?.toInt() ?? 0,
        rating: (j['rating'] as num?)?.toInt() ?? 1500,
        rank: (j['rank'] as num?)?.toInt(),
        solvedCount: (j['solvedCount'] as num?)?.toInt() ?? 0,
        solved: ((j['solved'] as List?) ?? [])
            .map((e) => SolvedProblem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ProfileRepository {
  ProfileRepository(this._dio);
  final Dio _dio;

  Future<Profile> get() async {
    final res = await _dio.get('/me/profile');
    return Profile.fromJson(res.data as Map<String, dynamic>);
  }
}

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository(ref.read(dioProvider)));

final profileProvider = FutureProvider<Profile>((ref) => ref.read(profileRepositoryProvider).get());
