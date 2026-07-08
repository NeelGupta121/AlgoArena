import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class LeaderboardEntry {
  LeaderboardEntry({
    required this.rank,
    required this.rating,
    required this.handle,
    required this.name,
    this.avatarUrl,
  });

  final int rank;
  final int rating;
  final String handle;
  final String name;
  final String? avatarUrl;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: (j['rank'] as num).toInt(),
        rating: (j['rating'] as num).toInt(),
        handle: j['handle'] as String,
        name: j['name'] as String,
        avatarUrl: j['avatarUrl'] as String?,
      );
}

class MyRating {
  MyRating({required this.rating, this.rank});
  final int rating;
  final int? rank;

  factory MyRating.fromJson(Map<String, dynamic> j) => MyRating(
        rating: (j['rating'] as num).toInt(),
        rank: (j['rank'] as num?)?.toInt(),
      );
}

class RankingRepository {
  RankingRepository(this._dio);
  final Dio _dio;

  Future<List<LeaderboardEntry>> leaderboard() async {
    final res = await _dio.get('/leaderboard');
    return (res.data as List)
        .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MyRating> myRating() async {
    final res = await _dio.get('/ratings/me');
    return MyRating.fromJson(res.data as Map<String, dynamic>);
  }
}

final rankingRepositoryProvider =
    Provider<RankingRepository>((ref) => RankingRepository(ref.read(dioProvider)));

final leaderboardProvider = FutureProvider<List<LeaderboardEntry>>(
  (ref) => ref.read(rankingRepositoryProvider).leaderboard(),
);

final myRatingProvider =
    FutureProvider<MyRating>((ref) => ref.read(rankingRepositoryProvider).myRating());
