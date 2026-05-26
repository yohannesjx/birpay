import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../data/mock_data.dart';

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recent = MockData.miniApps.where((m) => m.isRecent).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Services')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          // Search
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search services',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 20),

          // Recently used
          if (recent.isNotEmpty) ...[
            const SectionHeader(title: 'Recently used'),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recent.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final m = recent[i];
                  return _RecentAppChip(
                    label: m.name,
                    icon: IconData(
                      m.iconCodePoint,
                      fontFamily: 'MaterialIcons',
                    ),
                    color: Color(m.colorValue),
                    isDark: isDark,
                    onTap: () => context.push(m.routePath),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],

          // All services
          const SectionHeader(title: 'All services'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.82,
            ),
            itemCount: MockData.miniApps.length,
            itemBuilder: (_, i) {
              final m = MockData.miniApps[i];
              return _ServiceTile(
                label: m.name,
                icon: IconData(m.iconCodePoint, fontFamily: 'MaterialIcons'),
                color: Color(m.colorValue),
                isDark: isDark,
                onTap: () => context.push(m.routePath),
              );
            },
          ),
          const SizedBox(height: 24),

          // Categories
          const SectionHeader(title: 'Categories'),
          CustomCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _CategoryTile(
                  icon: Icons.restaurant_rounded,
                  label: 'Food & delivery',
                  color: const Color(0xFFE85D4C),
                  onTap: () => context.push('/mini-apps/food'),
                ),
                const Divider(height: 1, indent: 56),
                _CategoryTile(
                  icon: Icons.bolt_rounded,
                  label: 'Utilities & bills',
                  color: const Color(0xFF1A6FA8),
                  onTap: () => context.push('/mini-apps/bills'),
                ),
                const Divider(height: 1, indent: 56),
                _CategoryTile(
                  icon: Icons.storefront_rounded,
                  label: 'Shopping',
                  color: const Color(0xFF7B4BB7),
                  onTap: () => context.push('/mini-apps/store'),
                ),
                const Divider(height: 1, indent: 56),
                _CategoryTile(
                  icon: Icons.directions_car_rounded,
                  label: 'Transport & ride',
                  color: const Color(0xFF2D6A9F),
                  onTap: () => context.push('/mini-apps/web/ride'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _RecentAppChip extends StatelessWidget {
  const _RecentAppChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.25 : 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.25 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35),
      ),
    );
  }
}
