import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/api_client.dart';
import '../../core/env.dart';

class AppUser {
  AppUser({
    required this.id,
    required this.email,
    required this.handle,
    required this.name,
    this.avatarUrl,
    this.role = 'USER',
  });

  final String id;
  final String email;
  final String handle;
  final String name;
  final String? avatarUrl;
  final String role; // 'USER' | 'ADMIN'

  bool get isAdmin => role == 'ADMIN';

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        email: json['email'] as String,
        handle: json['handle'] as String,
        name: json['name'] as String,
        avatarUrl: json['avatarUrl'] as String?,
        role: (json['role'] as String?) ?? 'USER',
      );
}

class AuthRepository {
  AuthRepository({
    required Dio dio,
    required GoogleSignIn googleSignIn,
    required TokenStore tokenStore,
  })  : _dio = dio,
        _googleSignIn = googleSignIn,
        _store = tokenStore;

  final Dio _dio;
  final GoogleSignIn _googleSignIn;
  final TokenStore _store;

  /// Full Google login flow: consent → ID token → backend exchange → store JWTs.
  /// Returns null if the user cancels the Google consent dialog.
  Future<AppUser?> signInWithGoogle() async {
    final account = await _googleSignIn.signIn();
    if (account == null) return null; // cancelled

    final googleAuth = await account.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) {
      throw Exception('Google did not return an ID token');
    }

    final res = await _dio.post('/auth/google', data: {'idToken': idToken});
    await _store.save(
      access: res.data['accessToken'] as String,
      refresh: res.data['refreshToken'] as String,
    );
    return AppUser.fromJson(res.data['user'] as Map<String, dynamic>);
  }

  /// Resolve the current user from a stored session (used on app start).
  Future<AppUser?> currentUser() async {
    final res = await _dio.get('/auth/me');
    return AppUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> signOut() async {
    final refresh = await _store.refreshToken;
    if (refresh != null) {
      try {
        await _dio.post('/auth/logout', data: {'refreshToken': refresh});
      } catch (_) {/* best effort */}
    }
    await _googleSignIn.signOut();
    await _store.clear();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.read(dioProvider),
    tokenStore: ref.read(tokenStoreProvider),
    googleSignIn: GoogleSignIn(
      scopes: const ['email', 'profile'],
      // Ensures the returned ID token's audience matches the backend's verifier.
      serverClientId: Env.googleServerClientId,
    ),
  );
});
