import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class ContestSummary {
  ContestSummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.status,
    required this.startsAt,
    required this.problemCount,
    required this.participantCount,
  });

  final String id;
  final String slug;
  final String title;
  final String status;
  final DateTime startsAt;
  final int problemCount;
  final int participantCount;

  factory ContestSummary.fromJson(Map<String, dynamic> j) {
    final count = j['_count'] as Map<String, dynamic>?;
    return ContestSummary(
      id: j['id'] as String,
      slug: j['slug'] as String,
      title: j['title'] as String,
      status: j['status'] as String,
      startsAt: DateTime.parse(j['startsAt'] as String),
      problemCount: (count?['problems'] as num?)?.toInt() ?? 0,
      participantCount: (count?['participations'] as num?)?.toInt() ?? 0,
    );
  }
}

class ContestProblemRef {
  ContestProblemRef({
    required this.slug,
    required this.title,
    required this.difficulty,
    required this.points,
    required this.ordinal,
  });

  final String slug;
  final String title;
  final String difficulty;
  final int points;
  final int ordinal;

  factory ContestProblemRef.fromJson(Map<String, dynamic> j) {
    final p = j['problem'] as Map<String, dynamic>;
    return ContestProblemRef(
      slug: p['slug'] as String,
      title: p['title'] as String,
      difficulty: p['difficulty'] as String,
      points: (j['points'] as num).toInt(),
      ordinal: (j['ordinal'] as num).toInt(),
    );
  }
}

class ContestDetail {
  ContestDetail({
    required this.id,
    required this.slug,
    required this.title,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.problems,
  });

  final String id;
  final String slug;
  final String title;
  final String status;
  final DateTime startsAt;
  final DateTime endsAt;
  final List<ContestProblemRef> problems;

  factory ContestDetail.fromJson(Map<String, dynamic> j) => ContestDetail(
        id: j['id'] as String,
        slug: j['slug'] as String,
        title: j['title'] as String,
        status: j['status'] as String,
        startsAt: DateTime.parse(j['startsAt'] as String),
        endsAt: DateTime.parse(j['endsAt'] as String),
        problems: ((j['problems'] as List?) ?? [])
            .map((e) => ContestProblemRef.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class StandingRow {
  StandingRow({
    required this.rank,
    required this.handle,
    required this.name,
    required this.solved,
    required this.penalty,
  });

  final int rank;
  final String handle;
  final String name;
  final int solved;
  final int penalty;

  factory StandingRow.fromJson(Map<String, dynamic> j) => StandingRow(
        rank: (j['rank'] as num).toInt(),
        handle: j['handle'] as String,
        name: j['name'] as String,
        solved: (j['solved'] as num).toInt(),
        penalty: (j['penalty'] as num).toInt(),
      );
}

class ContestsRepository {
  ContestsRepository(this._dio);
  final Dio _dio;

  Future<List<ContestSummary>> list() async {
    final res = await _dio.get('/contests');
    return (res.data as List)
        .map((e) => ContestSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ContestDetail> get(String slug) async {
    final res = await _dio.get('/contests/$slug');
    return ContestDetail.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<StandingRow>> standings(String slug) async {
    final res = await _dio.get('/contests/$slug/standings');
    return (res.data as List)
        .map((e) => StandingRow.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> join(String contestId) async {
    await _dio.post('/contests/$contestId/join');
  }
}

final contestsRepositoryProvider =
    Provider<ContestsRepository>((ref) => ContestsRepository(ref.read(dioProvider)));

final contestsProvider =
    FutureProvider<List<ContestSummary>>((ref) => ref.read(contestsRepositoryProvider).list());

final contestDetailProvider = FutureProvider.family<ContestDetail, String>(
  (ref, slug) => ref.read(contestsRepositoryProvider).get(slug),
);

final contestStandingsProvider = FutureProvider.family<List<StandingRow>, String>(
  (ref, slug) => ref.read(contestsRepositoryProvider).standings(slug),
);
