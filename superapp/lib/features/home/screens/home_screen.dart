import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock_data.dart';
import '../../../data/models/promotion.dart';
import '../../../data/models/user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/wallet_provider.dart';

// ─── Header colours ───────────────────────────────────────────────────────────
const _kHeaderBg = Color(0xFF0D7A75);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tabIndex = 0;

  static const _tabs = ['Regular', 'Food', 'Ride', 'Bills', 'Living'];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final balance = ref.watch(walletBalanceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF4F5F7),
      body: Column(
        children: [
          // ── Blue header ─────────────────────────────────────────────────────
          _buildHeader(context, user, balance),

          // ── Scrollable white body ────────────────────────────────────────────
          Expanded(child: _buildBody(context, isDark)),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, MockUser user, double balance) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: _kHeaderBg,
      padding: EdgeInsets.fromLTRB(16, top + 10, 16, 14),
      child: Column(
        children: [
          // Search bar row
          Row(
            children: [
              // Search pill
              Expanded(
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        Icon(
                          Icons.search,
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Search ${AppConfig.appName}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 18,
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Search',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Avatar
              GestureDetector(
                onTap: () => context.go('/profile'),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white.withValues(alpha: 0.22),
                  child: Text(
                    user.avatarInitials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Quick actions
          _QuickActionsRow(),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // BODY
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildBody(BuildContext context, bool isDark) {
    final cardBg = isDark ? AppColors.darkSurface : Colors.white;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ── Service tabs + grid on white card ──────────────────────────────────
        Container(
          color: cardBg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tab row
              _ServiceTabBar(
                tabs: _tabs,
                selectedIndex: _tabIndex,
                onTap: (i) => setState(() => _tabIndex = i),
              ),
              // Service grid
              _ServiceGrid(onTap: _onServiceTap),
              const SizedBox(height: 6),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Notification strip ──────────────────────────────────────────────────
        Container(
          color: cardBg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: _NotificationStrip(),
        ),

        const SizedBox(height: 8),

        // ── Special Offers ──────────────────────────────────────────────────────
        Container(
          color: cardBg,
          padding: const EdgeInsets.fromLTRB(16, 14, 0, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    Text(
                      'Special Offers',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {},
                      child: Row(
                        children: [
                          Text(
                            'More',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withValues(alpha: 0.45),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 78,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: MockData.promotions.length,
                  itemBuilder: (_, i) =>
                      _OfferCard(promo: MockData.promotions[i]),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Discover Addis ──────────────────────────────────────────────────────
        Container(
          color: cardBg,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Discover Addis Ababa',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: MockData.discoverPlaces.take(2).map((place) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: place == MockData.discoverPlaces.first ? 8 : 0,
                      ),
                      child: _DiscoverCard(place: place),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // ── Recent activity (compact) ───────────────────────────────────────────
        Container(
          color: cardBg,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Recent Activity',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => context.push('/transactions'),
                    child: Row(
                      children: [
                        Text(
                          'More',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.45),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _RecentTransactions(),
            ],
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  void _onServiceTap(BuildContext context, String id) {
    switch (id) {
      case 'send':
        context.push('/send');
      case 'bills':
      case 'topup':
        context.push('/mini-apps/bills');
      case 'pocket':
        context.go('/wallet');
      default:
        context.go('/services');
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// QUICK ACTIONS ROW  (outlined icon boxes on blue, like reference)
// ─────────────────────────────────────────────────────────────────────────────
class _QuickActionsRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(walletBalanceProvider);

    final actions = [
      _QuickAction(
        icon: Icons.qr_code_scanner_rounded,
        label: 'Scan',
        route: '/scan',
      ),
      _QuickAction(
        icon: Icons.swap_horiz_rounded,
        label: 'Pay/Receive',
        route: '/scan',
        subLabel: CurrencyFormatter.format(balance),
        showBalance: true,
      ),
      _QuickAction(
        icon: Icons.near_me_rounded,
        label: 'Transport',
        route: '/services',
      ),
      _QuickAction(
        icon: Icons.account_balance_wallet_rounded,
        label: 'Pocket',
        route: '/wallet',
      ),
    ];

    return Row(
      children: actions
          .map((a) => Expanded(child: _quickItem(context, a)))
          .toList(),
    );
  }

  Widget _quickItem(BuildContext context, _QuickAction a) {
    return GestureDetector(
      onTap: () => context.push(a.route),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.45),
                width: 1.2,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(a.icon, color: Colors.white, size: 22),
                if (a.showBalance) ...[
                  const SizedBox(height: 2),
                  Text(
                    a.subLabel ?? '',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 7,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            a.label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _QuickAction {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.route,
    this.subLabel,
    this.showBalance = false,
  });

  final IconData icon;
  final String label;
  final String route;
  final String? subLabel;
  final bool showBalance;
}

// ─────────────────────────────────────────────────────────────────────────────
// SERVICE TAB BAR
// ─────────────────────────────────────────────────────────────────────────────
class _ServiceTabBar extends StatelessWidget {
  const _ServiceTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppColors.primaryLight : _kHeaderBg;
    final inactiveColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final selected = i == selectedIndex;
          return GestureDetector(
            onTap: () => onTap(i),
            child: Container(
              padding: const EdgeInsets.fromLTRB(2, 12, 14, 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected ? activeColor : Colors.transparent,
                    width: 2.5,
                  ),
                ),
              ),
              child: Text(
                tabs[i],
                style: TextStyle(
                  color: selected ? activeColor : inactiveColor,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  fontSize: 15,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SERVICE GRID  (4 cols × 3 rows = 12 items)
// ─────────────────────────────────────────────────────────────────────────────
class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({required this.onTap});

  final void Function(BuildContext, String) onTap;

  @override
  Widget build(BuildContext context) {
    final services = MockData.homeServices;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: List.generate(3, (row) {
        return Row(
          children: List.generate(4, (col) {
            final idx = row * 4 + col;
            if (idx >= services.length) {
              return const Expanded(child: SizedBox());
            }
            final s = services[idx];
            return Expanded(
              child: _ServiceItem(
                service: s,
                isDark: isDark,
                onTap: () => onTap(context, s.id),
              ),
            );
          }),
        );
      }),
    );
  }
}

class _ServiceItem extends StatelessWidget {
  const _ServiceItem({
    required this.service,
    required this.isDark,
    required this.onTap,
  });

  final HomeServiceItem service;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconBg = Color(service.color);
    final isNew = service.id == 'pocket' || service.id == 'birscore';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Icon circle
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: iconBg.withValues(alpha: isDark ? 0.25 : 0.13),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(service.icon, color: iconBg, size: 24),
                ),
                // "New" dot
                if (isNew)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              service.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.darkTextPrimary
                    : AppColors.lightTextPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NOTIFICATION STRIP
// ─────────────────────────────────────────────────────────────────────────────
class _NotificationStrip extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => context.go('/messages'),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_outlined,
            color: Color(0xFFD4A017),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${MockData.unreadNotifications} new notification(s)',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontSize: 14),
            ),
          ),
          Container(
            width: 7,
            height: 7,
            margin: const EdgeInsets.only(right: 6),
            decoration: const BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
          ),
          Icon(
            Icons.chevron_right,
            size: 18,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OFFER CARD  (horizontal compact card matching reference style)
// ─────────────────────────────────────────────────────────────────────────────
class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.promo});

  final MockPromotion promo;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeColors = [
      const Color(0xFF7B4BB7),
      const Color(0xFF0B7A6E),
      const Color(0xFFB7791F),
    ];
    final idx = MockData.promotions.indexOf(promo).clamp(0, 2);
    final badgeColor = badgeColors[idx];

    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF252830) : const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.07),
          ),
        ),
        child: Row(
          children: [
            // Thumbnail
            Container(
              width: 72,
              decoration: BoxDecoration(
                color: Color(promo.gradientStart),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(9),
                ),
              ),
              child: Icon(
                IconData(promo.iconCodePoint, fontFamily: 'MaterialIcons'),
                color: Colors.white.withValues(alpha: 0.9),
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    promo.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          promo.subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        ' Go now!',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Badge
            Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                promo.badge,
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DISCOVER CARD  (side-by-side image cards with tag overlay)
// ─────────────────────────────────────────────────────────────────────────────
class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard({required this.place});

  final DiscoverPlace place;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/merchants'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 110,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(place.colorValue),
                Color(place.colorValue).withValues(alpha: 0.75),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Decorative pattern
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(
                  Icons.location_city_rounded,
                  size: 80,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              // Tag pill
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: Colors.white,
                        size: 10,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        place.tag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Title
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Text(
                  place.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RECENT TRANSACTIONS (compact list)
// ─────────────────────────────────────────────────────────────────────────────
class _RecentTransactions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactions = ref
        .watch(walletProvider)
        .transactions
        .take(3)
        .toList();

    if (transactions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: Text('No transactions yet')),
      );
    }

    return Column(
      children: transactions.map((t) {
        final isCredit = t.isCredit;
        final prefix = isCredit ? '+' : '-';
        final amountColor = isCredit
            ? AppColors.success
            : AppColors.lightTextPrimary;

        return InkWell(
          onTap: () => context.push('/transactions/${t.id}'),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCredit
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    color: isCredit ? AppColors.success : AppColors.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        t.subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Amount
                Text(
                  '$prefix${CurrencyFormatter.format(t.amount)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: amountColor,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
