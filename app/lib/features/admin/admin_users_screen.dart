import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets/difficulty_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/skeleton.dart';
import 'admin_repository.dart';

const _adminColor = AppColors.primary;
const _userColor = Color(0xFF94A3B8);

/// Promote/demote users between USER and ADMIN. The server blocks changing your
/// own role and demoting the last remaining admin, so those failures surface as
/// snackbars rather than being prevented here.
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminUsersProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Could not load users',
          message: adminErrorMessage(e),
        ),
        data: (users) {
          if (users.isEmpty) {
            return const EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'No users yet',
              message: 'Users appear here after they sign in.',
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(adminUsersProvider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                  child: Text(
                    'Promote trusted users to ADMIN so they can author content. '
                    'You cannot change your own role, and the last admin cannot be demoted.',
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                  ),
                ),
                for (final u in users) _UserRow(user: u),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _UserRow extends ConsumerWidget {
  const _UserRow({required this.user});
  final AdminUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final color = user.isAdmin ? _adminColor : _userColor;
    final initial = (user.name.isNotEmpty ? user.name[0] : '?').toUpperCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color.withOpacity(0.15),
            child: Text(initial, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(user.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(user.role, color: color),
                  ],
                ),
                const SizedBox(height: 2),
                Text('${user.email}  ·  @${user.handle}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          user.isAdmin
              ? OutlinedButton(
                  onPressed: () => _setRole(context, ref, user, 'USER'),
                  child: const Text('Make user'),
                )
              : FilledButton(
                  onPressed: () => _setRole(context, ref, user, 'ADMIN'),
                  child: const Text('Make admin'),
                ),
        ],
      ),
    );
  }

  Future<void> _setRole(
      BuildContext context, WidgetRef ref, AdminUser user, String role) async {
    // Confirm demotions (they remove authoring access).
    if (role == 'USER') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Demote ${user.name}?'),
          content: const Text('They will lose content-authoring access.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Demote'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await ref.read(adminRepositoryProvider).setUserRole(user.id, role);
      ref.invalidate(adminUsersProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${user.name} is now ${role == 'ADMIN' ? 'an ADMIN' : 'a USER'}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(adminErrorMessage(e))));
      }
    }
  }
}
