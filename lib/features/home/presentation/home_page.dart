import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_provider.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../shared/widgets/adaptive_grid.dart';
import '../../../shared/widgets/content_constraint.dart';

/// Responsive home screen featuring a demo grid whose column count adapts
/// to window size classes (1 column compact, 2 medium, 3 expanded, 4 large+).
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final windowSize = context.windowSize;
    final columns = AdaptiveGrid.columnCount(windowSize);

    final demoCards = [
      (
        title: 'Active Patients',
        value: '1,248',
        icon: Icons.people_alt_outlined,
        color: theme.colorScheme.primary,
      ),
      (
        title: 'Pending Doses',
        value: '38',
        icon: Icons.medication_outlined,
        color: theme.colorScheme.tertiary,
      ),
      (
        title: 'Completed Today',
        value: '142',
        icon: Icons.task_alt_outlined,
        color: theme.colorScheme.secondary,
      ),
      (
        title: 'Adverse Reports',
        value: '0',
        icon: Icons.shield_outlined,
        color: theme.colorScheme.outline,
      ),
      (
        title: 'Inventory Batches',
        value: '84',
        icon: Icons.inventory_2_outlined,
        color: theme.colorScheme.primary,
      ),
      (
        title: 'Temperature Alerts',
        value: 'None',
        icon: Icons.thermostat_outlined,
        color: theme.colorScheme.tertiary,
      ),
      (
        title: 'Staff On Duty',
        value: '16',
        icon: Icons.badge_outlined,
        color: theme.colorScheme.secondary,
      ),
      (
        title: 'Compliance Rate',
        value: '99.4%',
        icon: Icons.verified_outlined,
        color: theme.colorScheme.primary,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Dashboard'),
        centerTitle: true,
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ContentConstraint(
              maxWidth: 1200,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Banner
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.primaryContainer.withValues(
                      alpha: 0.4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 36,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'You are logged in!',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Layout: ${windowSize.name.toUpperCase()} ($columns ${columns == 1 ? 'column' : 'columns'})',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Section Header
                  Text(
                    'Quick Metrics',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Adaptive Grid Demo (8 cards)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: demoCards.length,
                    gridDelegate: AdaptiveGrid.fixedCrossAxis(
                      windowSize: windowSize,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      mainAxisExtent: 88,
                    ),
                    itemBuilder: (context, index) {
                      final item = demoCards[index];
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: item.color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  item.icon,
                                  color: item.color,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.value,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
