import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'auth_repository.dart';

/// Holds the authenticated user (or null). `build()` restores an existing
/// session on app start; UI watches this for login state + loading/errors.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final store = ref.read(tokenStoreProvider);
    if (await store.accessToken == null) return null;
    try {
      return await ref.read(authRepositoryProvider).currentUser();
    } catch (_) {
      return null; // stale/invalid session
    }
  }

  Future<void> signIn() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(authRepositoryProvider).signInWithGoogle(),
    );
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncValue.data(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);
