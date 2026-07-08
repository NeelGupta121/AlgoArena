import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class Verdict {
  Verdict({
    required this.status,
    required this.passedCount,
    required this.totalCount,
    this.runtimeMs,
    this.memoryKb,
    this.message,
  });

  final String status; // ACCEPTED / WRONG_ANSWER / TLE / RUNTIME_ERROR / COMPILE_ERROR ...
  final int passedCount;
  final int totalCount;
  final int? runtimeMs;
  final int? memoryKb;
  final String? message;

  bool get accepted => status == 'ACCEPTED';

  factory Verdict.fromJson(Map<String, dynamic> json) => Verdict(
        status: json['status'] as String,
        passedCount: (json['passedCount'] as num?)?.toInt() ?? 0,
        totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
        runtimeMs: (json['runtimeMs'] as num?)?.toInt(),
        memoryKb: (json['memoryKb'] as num?)?.toInt(),
        message: json['message'] as String?,
      );
}

class RunCase {
  RunCase({
    required this.ordinal,
    required this.status,
    this.input,
    this.expectedOutput,
    this.actualOutput,
    this.runtimeMs,
    this.message,
  });

  final int ordinal;
  final String status;
  final String? input;
  final String? expectedOutput;
  final String? actualOutput;
  final int? runtimeMs;
  final String? message;

  bool get accepted => status == 'ACCEPTED';

  factory RunCase.fromJson(Map<String, dynamic> json) => RunCase(
        ordinal: (json['ordinal'] as num?)?.toInt() ?? 0,
        status: json['status'] as String,
        input: json['input'] as String?,
        expectedOutput: json['expectedOutput'] as String?,
        actualOutput: json['actualOutput'] as String?,
        runtimeMs: (json['runtimeMs'] as num?)?.toInt(),
        message: json['message'] as String?,
      );
}

class RunResult {
  RunResult({
    required this.status,
    required this.passedCount,
    required this.totalCount,
    this.runtimeMs,
    this.message,
    required this.cases,
  });

  final String status;
  final int passedCount;
  final int totalCount;
  final int? runtimeMs;
  final String? message;
  final List<RunCase> cases;

  bool get accepted => status == 'ACCEPTED';

  factory RunResult.fromJson(Map<String, dynamic> json) => RunResult(
        status: json['status'] as String,
        passedCount: (json['passedCount'] as num?)?.toInt() ?? 0,
        totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
        runtimeMs: (json['runtimeMs'] as num?)?.toInt(),
        message: json['message'] as String?,
        cases: ((json['cases'] as List?) ?? [])
            .map((e) => RunCase.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class SubmissionSummary {
  SubmissionSummary({
    required this.id,
    required this.status,
    required this.language,
    required this.passedCount,
    required this.totalCount,
    this.runtimeMs,
    required this.createdAt,
  });

  final String id;
  final String status;
  final String language;
  final int passedCount;
  final int totalCount;
  final int? runtimeMs;
  final DateTime createdAt;

  bool get accepted => status == 'ACCEPTED';

  factory SubmissionSummary.fromJson(Map<String, dynamic> j) => SubmissionSummary(
        id: j['id'] as String,
        status: j['status'] as String,
        language: j['language'] as String,
        passedCount: (j['passedCount'] as num?)?.toInt() ?? 0,
        totalCount: (j['totalCount'] as num?)?.toInt() ?? 0,
        runtimeMs: (j['runtimeMs'] as num?)?.toInt(),
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

class SubmissionsRepository {
  SubmissionsRepository(this._dio);
  final Dio _dio;

  Future<Verdict> submit({
    required String problemId,
    required String language, // EditorLang.apiValue
    required String sourceCode,
  }) async {
    final res = await _dio.post('/submissions', data: {
      'problemId': problemId,
      'language': language,
      'sourceCode': sourceCode,
      'tzOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
    });
    return Verdict.fromJson(res.data as Map<String, dynamic>);
  }

  /// Run against sample cases only (no persistence). Returns per-case detail.
  Future<RunResult> runSamples({
    required String problemId,
    required String language,
    required String sourceCode,
  }) async {
    final res = await _dio.post('/submissions/run', data: {
      'problemId': problemId,
      'language': language,
      'sourceCode': sourceCode,
    });
    return RunResult.fromJson(res.data as Map<String, dynamic>);
  }

  /// Recent submissions for a problem (summary only — no source code).
  Future<List<SubmissionSummary>> list(String problemId) async {
    final res = await _dio.get('/submissions', queryParameters: {'problemId': problemId});
    return (res.data as List)
        .map((e) => SubmissionSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final submissionsRepositoryProvider =
    Provider<SubmissionsRepository>((ref) => SubmissionsRepository(ref.read(dioProvider)));

final problemSubmissionsProvider = FutureProvider.family<List<SubmissionSummary>, String>(
  (ref, problemId) => ref.read(submissionsRepositoryProvider).list(problemId),
);
