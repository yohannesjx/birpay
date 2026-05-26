import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/mock_data.dart';
import '../providers/payment_provider.dart';

class SendMoneyScreen extends ConsumerWidget {
  const SendMoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send money')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search contacts',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingMd,
            ),
            child: Text(
              'On ${AppConfig.appName}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: MockData.contacts.length,
              itemBuilder: (_, i) {
                final c = MockData.contacts[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    child: Text(
                      c.initials,
                      style: const TextStyle(color: AppColors.primary),
                    ),
                  ),
                  title: Text(c.name),
                  subtitle: Text(
                    '${c.phone}${c.isOnBirPay ? "" : " · Invite"}',
                  ),
                  trailing: c.isOnBirPay
                      ? const Icon(Icons.chevron_right_rounded)
                      : TextButton(
                          onPressed: () {},
                          child: const Text('Invite'),
                        ),
                  onTap: c.isOnBirPay
                      ? () {
                          ref.read(paymentProvider.notifier).selectContact(c);
                          context.push('/send/confirm');
                        }
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
