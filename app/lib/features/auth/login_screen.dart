import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.brand),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.terminal_rounded, color: Colors.white, size: 46),
                      ),
                      const SizedBox(height: 24),
                      Text('AlgoArena',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(color: Colors.white, fontSize: 42)),
                      const SizedBox(height: 10),
                      const Text(
                        'Master DSA. Practice. Compete. Climb the ranks.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.4),
                      ),
                      const SizedBox(height: 32),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [_pill('Learn'), _pill('Practice'), _pill('Contests'), _pill('Design')],
                      ),
                      const SizedBox(height: 40),
                      if (auth.isLoading)
                        const CircularProgressIndicator(color: Colors.white)
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                            ),
                            icon: const Icon(Icons.login_rounded),
                            label: const Text('Sign in with Google'),
                            onPressed: () => ref.read(authControllerProvider.notifier).signIn(),
                          ),
                        ),
                      if (auth.hasError)
                        const Padding(
                          padding: EdgeInsets.only(top: 16),
                          child: Text('Sign-in failed. Please try again.',
                              style: TextStyle(color: Colors.white)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
