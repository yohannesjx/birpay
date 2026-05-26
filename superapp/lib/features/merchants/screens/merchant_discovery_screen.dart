import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/merchant_card.dart';
import '../../../data/mock_data.dart';

class MerchantDiscoveryScreen extends StatelessWidget {
  const MerchantDiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Discover merchants')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search in Addis Ababa',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.tune_rounded),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['All', 'Café', 'Food', 'Grocery', 'Pharmacy']
                  .map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(c),
                        selected: c == 'All',
                        onSelected: (_) {},
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              itemCount: MockData.merchants.length,
              itemBuilder: (_, i) =>
                  MerchantCard(merchant: MockData.merchants[i], onTap: () {}),
            ),
          ),
        ],
      ),
    );
  }
}
