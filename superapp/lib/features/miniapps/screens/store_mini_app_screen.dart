import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock_data.dart';
import '../../../data/models/product.dart';
import '../providers/cart_provider.dart';
import '../widgets/mini_app_container.dart';
import 'mini_app_checkout_screen.dart';

class StoreMiniAppScreen extends ConsumerStatefulWidget {
  const StoreMiniAppScreen({super.key});

  @override
  ConsumerState<StoreMiniAppScreen> createState() => _StoreMiniAppScreenState();
}

class _StoreMiniAppScreenState extends ConsumerState<StoreMiniAppScreen> {
  MockProduct? _detail;

  @override
  Widget build(BuildContext context) {
    if (_detail != null) {
      final p = _detail!;
      return MiniAppContainer(
        title: p.name,
        subtitle: p.merchantName,
        onBack: () => setState(() => _detail = null),
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Color(p.colorValue).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  IconData(p.iconCodePoint, fontFamily: 'MaterialIcons'),
                  size: 64,
                  color: Color(p.colorValue),
                ),
              ),
              const SizedBox(height: 16),
              Text(p.description, style: Theme.of(context).textTheme.bodyLarge),
              Text(p.nameAm, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Text(
                CurrencyFormatter.format(p.price),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () {
                  ref
                      .read(storeCartProvider.notifier)
                      .add(CartItem(id: p.id, name: p.name, price: p.price));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to cart')),
                  );
                },
                child: const Text('Add to cart'),
              ),
            ],
          ),
        ),
      );
    }

    return MiniAppContainer(
      title: 'BirShop',
      subtitle: 'ብርሾፕ',
      actions: [
        IconButton(
          onPressed: ref.watch(storeCartProvider).isEmpty
              ? null
              : () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => MiniAppCheckoutScreen(
                      cartProvider: storeCartProvider,
                      title: 'BirShop checkout',
                    ),
                  ),
                ),
          icon: Badge(
            isLabelVisible: ref.watch(storeCartProvider).isNotEmpty,
            label: Text('${ref.watch(storeCartProvider).length}'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
        ),
      ],
      child: ListView.builder(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        itemCount: MockData.products.length,
        itemBuilder: (_, i) {
          final p = MockData.products[i];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(p.colorValue).withValues(alpha: 0.15),
                child: Icon(
                  IconData(p.iconCodePoint, fontFamily: 'MaterialIcons'),
                  color: Color(p.colorValue),
                ),
              ),
              title: Text(p.name),
              subtitle: Text(
                '${p.merchantName} · ${CurrencyFormatter.format(p.price)}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => setState(() => _detail = p),
            ),
          );
        },
      ),
    );
  }
}
