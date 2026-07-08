import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/staggered_item.dart';
import '../../core/widgets/tap_scale.dart';
import 'admin_repository.dart';

/// Content-authoring hub. Reachable only by ADMINs (entry gated in Profile and
/// every /admin API is RolesGuard-protected). Lists the four content types with
/// live counts and routes to each manager.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    final scheme = Theme.of(context).colorScheme;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Content admin')),
        body: const EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Admins only',
          message: 'Your account does not have content-authoring access.',
        ),
      );
    }

    final topics = ref.watch(adminTopicsProvider).valueOrNull;
    final lessons = ref.watch(adminLessonsProvider).valueOrNull;
    final problems = ref.watch(adminProblemsProvider).valueOrNull;
    final design = ref.watch(adminDesignProvider).valueOrNull;
    final users = ref.watch(adminUsersProvider).valueOrNull;

    String count(int? n) => n == null ? '—' : '$n';

    final cards = <_AdminCardData>[
      _AdminCardData('Topics', 'Curriculum sections', Icons.category_rounded,
          AppColors.primary, count(topics?.length), '/admin/topics'),
      _AdminCardData('Lessons', 'Learn content (markdown)', Icons.menu_book_rounded,
          AppColors.secondary, count(lessons?.length), '/admin/lessons'),
      _AdminCardData('Problems', 'Practice + judge tests', Icons.code_rounded,
          AppColors.easy, count(problems?.length), '/admin/problems'),
      _AdminCardData('Design modules', 'HLD / LLD / System design',
          Icons.architecture_rounded, AppColors.pink, count(design?.length), '/admin/design'),
      _AdminCardData('Users', 'Promote / demote admins',
          Icons.manage_accounts_rounded, AppColors.medium, count(users?.length), '/admin/users'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Content admin')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Text(
              'Add and edit curriculum content. Changes go live immediately for all '
              'learners — no redeploy or re-seed needed.',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5),
            ),
          ),
          for (var i = 0; i < cards.length; i++)
            StaggeredItem(
              index: i,
              animationKey: 'admincard:${cards[i].route}',
              child: _AdminCard(data: cards[i]),
            ),
        ],
      ),
    );
  }
}

class _AdminCardData {
  const _AdminCardData(
      this.title, this.subtitle, this.icon, this.color, this.count, this.route);
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String count;
  final String route;
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.data});
  final _AdminCardData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TapScale(
      onTap: () => context.push(data.route),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: data.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(data.icon, color: data.color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                  const SizedBox(height: 3),
                  Text(data.subtitle,
                      style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                ],
              ),
            ),
            Text(data.count,
                style: TextStyle(
                    color: data.color, fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
