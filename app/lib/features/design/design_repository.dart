import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class DesignModuleSummary {
  DesignModuleSummary({
    required this.slug,
    required this.title,
    required this.type,
    required this.attempts,
    this.bestScore,
  });

  final String slug;
  final String title;
  final String type; // HLD | LLD | SYSTEM_DESIGN
  final int attempts;
  final int? bestScore;

  factory DesignModuleSummary.fromJson(Map<String, dynamic> j) => DesignModuleSummary(
        slug: j['slug'] as String,
        title: j['title'] as String,
        type: j['type'] as String,
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
        bestScore: (j['bestScore'] as num?)?.round(),
      );
}

class DesignSubmissionData {
  DesignSubmissionData({required this.answerJson, this.rubricScore, this.createdAt});

  final Map<String, dynamic> answerJson;
  final int? rubricScore;
  final DateTime? createdAt;

  factory DesignSubmissionData.fromJson(Map<String, dynamic> j) => DesignSubmissionData(
        answerJson: (j['answerJson'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
        rubricScore: (j['rubricScore'] as num?)?.round(),
        createdAt:
            j['createdAt'] != null ? DateTime.tryParse(j['createdAt'].toString()) : null,
      );
}

class DesignDetail {
  DesignDetail({
    required this.slug,
    required this.title,
    required this.type,
    required this.contentMarkdown,
    this.latestSubmission,
  });

  final String slug;
  final String title;
  final String type;
  final String contentMarkdown;
  final DesignSubmissionData? latestSubmission;

  factory DesignDetail.fromJson(Map<String, dynamic> j) => DesignDetail(
        slug: j['slug'] as String,
        title: j['title'] as String,
        type: j['type'] as String,
        contentMarkdown: j['contentMarkdown'] as String,
        latestSubmission: j['latestSubmission'] != null
            ? DesignSubmissionData.fromJson(
                (j['latestSubmission'] as Map).cast<String, dynamic>())
            : null,
      );
}

class DesignRepository {
  DesignRepository(this._dio);
  final Dio _dio;

  Future<List<DesignModuleSummary>> list() async {
    final res = await _dio.get('/design');
    return (res.data as List)
        .map((e) => DesignModuleSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<DesignDetail> get(String slug) async {
    final res = await _dio.get('/design/$slug');
    return DesignDetail.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> submit(
    String slug, {
    required Map<String, dynamic> answerJson,
    int? rubricScore,
  }) async {
    await _dio.post('/design/$slug/submit', data: {
      'answerJson': answerJson,
      if (rubricScore != null) 'rubricScore': rubricScore,
    });
  }
}

final designRepositoryProvider =
    Provider<DesignRepository>((ref) => DesignRepository(ref.read(dioProvider)));

final designListProvider = FutureProvider<List<DesignModuleSummary>>(
    (ref) => ref.read(designRepositoryProvider).list());

final designDetailProvider = FutureProvider.family<DesignDetail, String>(
  (ref, slug) => ref.read(designRepositoryProvider).get(slug),
);
