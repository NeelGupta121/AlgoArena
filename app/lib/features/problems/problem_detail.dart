import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

/// Languages the editor + judge support. `apiValue` matches the backend Language enum.
enum EditorLang {
  python('PYTHON', 'Python'),
  javascript('JAVASCRIPT', 'JavaScript'),
  java('JAVA', 'Java'),
  cpp('CPP', 'C++'),
  go('GO', 'Go');

  const EditorLang(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class SampleCase {
  SampleCase({required this.input, required this.expected});
  final String input;
  final String expected;
}

class ProblemDetail {
  ProblemDetail({
    required this.id,
    required this.slug,
    required this.title,
    required this.difficulty,
    required this.statementMarkdown,
    required this.constraints,
    required this.topicName,
    required this.leetcodeUrl,
    required this.samples,
    required this.templates,
  });

  final String id;
  final String slug;
  final String title;
  final String difficulty;
  final String statementMarkdown;
  final String? constraints;
  final String? topicName;
  final String? leetcodeUrl;
  final List<SampleCase> samples;
  final Map<String, String> templates; // apiValue -> starter code

  factory ProblemDetail.fromJson(Map<String, dynamic> json) {
    final templates = <String, String>{};
    for (final t in (json['codeTemplates'] as List? ?? [])) {
      templates[t['language'] as String] = t['template'] as String;
    }
    final samples = (json['testCases'] as List? ?? [])
        .map((c) => SampleCase(
              input: c['input'] as String,
              expected: c['expectedOutput'] as String,
            ))
        .toList();
    return ProblemDetail(
      id: json['id'] as String,
      slug: json['slug'] as String,
      title: json['title'] as String,
      difficulty: json['difficulty'] as String,
      statementMarkdown: json['statementMarkdown'] as String,
      constraints: json['constraints'] as String?,
      topicName: (json['topic'] as Map<String, dynamic>?)?['name'] as String?,
      leetcodeUrl: json['leetcodeUrl'] as String?,
      samples: samples,
      templates: templates,
    );
  }
}

class ProblemDetailRepository {
  ProblemDetailRepository(this._dio);
  final Dio _dio;

  Future<ProblemDetail> get(String slug) async {
    final res = await _dio.get('/problems/$slug');
    return ProblemDetail.fromJson(res.data as Map<String, dynamic>);
  }
}

final problemDetailRepositoryProvider =
    Provider<ProblemDetailRepository>((ref) => ProblemDetailRepository(ref.read(dioProvider)));

final problemDetailProvider = FutureProvider.family<ProblemDetail, String>(
  (ref, slug) => ref.read(problemDetailRepositoryProvider).get(slug),
);
