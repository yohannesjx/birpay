import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/custom_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/transaction_tile.dart';
import '../../../data/mock_data.dart';

class AdminPreviewScreen extends StatelessWidget {
  const AdminPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = MockData.adminStats;

    return Scaffold(
      appBar: AppBar(title: const Text('Admin preview')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Internal demo view — not connected to real data',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.4,
            children: [
              _StatCard(
                label: 'Total users',
                value: _formatCount(stats.totalUsers),
                icon: Icons.people_rounded,
              ),
              _StatCard(
                label: 'Merchants',
                value: _formatCount(stats.totalMerchants),
                icon: Icons.store_rounded,
              ),
              _StatCard(
                label: 'Txn volume',
                value: CurrencyFormatter.formatCompact(stats.transactionVolume),
                icon: Icons.trending_up_rounded,
              ),
              _StatCard(
                label: 'Pending KYC',
                value: stats.pendingKyc.toString(),
                icon: Icons.pending_actions_rounded,
                highlight: true,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Risk flags'),
          ...MockData.riskFlags.map(
            (r) => CustomCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.flag_rounded,
                    color: r.severity == 'High'
                        ? AppColors.error
                        : AppColors.warning,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Text(
                          '${r.severity} · ${_timeAgo(r.timestamp)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Recent transactions',
            actionLabel: '${stats.riskFlags} flags',
          ),
          CustomCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: MockData.transactions
                  .take(4)
                  .map((t) => TransactionTile(transaction: t))
                  .toList(),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Mini-app approvals'),
          CustomCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${stats.pendingMiniAppApprovals} pending reviews',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatCount(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }

  static String _timeAgo(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: highlight ? AppColors.warning : AppColors.primary),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
