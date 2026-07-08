import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';

class ServerDraft {
  ServerDraft({required this.code, required this.updatedAt});
  final String code;
  final DateTime updatedAt;

  factory ServerDraft.fromJson(Map<String, dynamic> j) => ServerDraft(
        code: j['code'] as String,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

class DraftsRepository {
  DraftsRepository(this._dio);
  final Dio _dio;

  Future<ServerDraft?> get(String problemId, String language) async {
    final res = await _dio.get('/drafts',
        queryParameters: {'problemId': problemId, 'language': language});
    if (res.data == null || res.data == '') return null;
    return ServerDraft.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> save(String problemId, String language, String code) async {
    await _dio.put('/drafts',
        data: {'problemId': problemId, 'language': language, 'code': code});
  }
}

final draftsRepositoryProvider =
    Provider<DraftsRepository>((ref) => DraftsRepository(ref.read(dioProvider)));
