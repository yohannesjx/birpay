import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/primary_button.dart';
import '../providers/auth_provider.dart';

class OtpScreen extends ConsumerWidget {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final isFayda = auth.isFaydaFlow;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isFayda) ...[
                Row(
                  children: [
                    Icon(
                      Icons.fingerprint_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Fayda phone verification',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Text(
                isFayda ? 'Confirm your number' : 'Verify your number',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                isFayda
                    ? 'Fayda sent a demo OTP to ${auth.phone.isEmpty ? "+251 91 234 5678" : auth.phone}. Use any 6 digits.'
                    : 'We sent a demo code to ${auth.phone.isEmpty ? "+251 91 234 5678" : auth.phone}. Use any 6 digits.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              TextField(
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: '• • • • • •',
                  counterText: '',
                ),
                onChanged: (v) => ref.read(authProvider.notifier).setOtp(v),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  auth.error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ],
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () {},
                  child: const Text('Resend code (demo)'),
                ),
              ),
              const Spacer(),
              PrimaryButton(
                label: isFayda ? 'Continue' : 'Verify & sign in',
                isLoading: auth.isLoading,
                onPressed: () async {
                  await ref.read(authProvider.notifier).verifyOtp();
                },
              ),
              if (isFayda) ...[
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Next: Fayda identity check (demo)',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
