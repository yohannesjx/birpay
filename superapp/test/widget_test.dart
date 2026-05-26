import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabank_superapp/app/app.dart';
import 'package:supabank_superapp/features/auth/providers/auth_provider.dart';

void main() {
  testWidgets('BirPay app smoke test', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) {
            final notifier = AuthNotifier();
            notifier.state = const AuthState(status: AuthStatus.onboarding);
            return notifier;
          }),
        ],
        child: const BirPayApp(),
      ),
    );
    await tester.pump();
    expect(find.text('Pay anywhere'), findsOneWidget);
  });
}
