import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'env.dart';

/// Persists JWT access + refresh tokens in platform secure storage.
class TokenStore {
  TokenStore(this._storage);
  final FlutterSecureStorage _storage;

  static const _access = 'access_token';
  static const _refresh = 'refresh_token';

  Future<String?> get accessToken => _storage.read(key: _access);
  Future<String?> get refreshToken => _storage.read(key: _refresh);

  Future<void> save({required String access, required String refresh}) async {
    await _storage.write(key: _access, value: access);
    await _storage.write(key: _refresh, value: refresh);
  }

  Future<void> clear() async {
    await _storage.delete(key: _access);
    await _storage.delete(key: _refresh);
  }
}

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => TokenStore(const FlutterSecureStorage()),
);

/// A configured Dio instance that:
///  - attaches the access token to every request
///  - transparently refreshes + retries once on 401
final dioProvider = Provider<Dio>((ref) {
  final store = ref.read(tokenStoreProvider);
  final dio = Dio(BaseOptions(baseUrl: Env.apiBaseUrl));
  // A bare client (no interceptors) used only for the refresh call, to avoid recursion.
  final bare = Dio(BaseOptions(baseUrl: Env.apiBaseUrl));

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await store.accessToken;
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (err, handler) async {
        final is401 = err.response?.statusCode == 401;
        final alreadyRetried = err.requestOptions.extra['retried'] == true;
        final refresh = await store.refreshToken;

        if (is401 && !alreadyRetried && refresh != null) {
          try {
            final res = await bare.post('/auth/refresh', data: {'refreshToken': refresh});
            await store.save(
              access: res.data['accessToken'] as String,
              refresh: res.data['refreshToken'] as String,
            );
            final opts = err.requestOptions
              ..extra['retried'] = true
              ..headers['Authorization'] = 'Bearer ${res.data['accessToken']}';
            final retry = await dio.fetch(opts);
            return handler.resolve(retry);
          } catch (_) {
            await store.clear(); // refresh failed → force re-login
          }
        }
        handler.next(err);
      },
    ),
  );

  return dio;
});
