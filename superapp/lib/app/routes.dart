import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin_preview/screens/admin_preview_screen.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/fayda_sign_in_screen.dart';
import '../features/auth/screens/fayda_verification_screen.dart';
import '../features/auth/screens/onboarding_screen.dart';
import '../features/auth/screens/otp_screen.dart';
import '../features/auth/screens/phone_login_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/home/screens/messages_screen.dart';
import '../features/merchants/screens/merchant_discovery_screen.dart';
import '../features/miniapps/screens/bills_mini_app_screen.dart';
import '../features/miniapps/screens/food_mini_app_screen.dart';
import '../features/miniapps/screens/mini_app_webview_screen.dart';
import '../features/miniapps/screens/store_mini_app_screen.dart';
import '../features/payments/screens/merchant_payment_screen.dart';
import '../features/payments/screens/payment_failed_screen.dart';
import '../features/payments/screens/payment_success_screen.dart';
import '../features/payments/screens/qr_scan_screen.dart';
import '../features/payments/screens/receive_screen.dart';
import '../features/payments/screens/send_money_screen.dart';
import '../features/payments/screens/send_confirm_screen.dart';
import '../features/profile/screens/fayda_verification_detail_screen.dart';
import '../features/profile/screens/kyc_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/services/screens/services_screen.dart';
import '../features/transactions/screens/transaction_detail_screen.dart';
import '../features/transactions/screens/transaction_history_screen.dart';
import '../features/wallet/screens/wallet_screen.dart';
import 'shell/main_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isAuth = auth.status == AuthStatus.authenticated;
      final isSplash = loc == '/';
      final isAuthFlow =
          loc.startsWith('/onboarding') ||
          loc.startsWith('/fayda') ||
          loc == '/login' ||
          loc == '/otp';

      if (auth.status == AuthStatus.unauthenticated && !isSplash) {
        return '/';
      }
      if (auth.status == AuthStatus.onboarding && loc != '/onboarding') {
        return '/onboarding';
      }
      if (auth.status == AuthStatus.faydaSignIn && loc != '/fayda/sign-in') {
        return '/fayda/sign-in';
      }
      if (auth.status == AuthStatus.phoneEntry && loc != '/login') {
        return '/login';
      }
      if (auth.status == AuthStatus.otpVerification) {
        final otpPath = auth.isFaydaFlow ? '/fayda/otp' : '/otp';
        if (loc != otpPath) return otpPath;
      }
      if (auth.status == AuthStatus.faydaVerification &&
          loc != '/fayda/verify') {
        return '/fayda/verify';
      }
      if (isAuth && (isSplash || isAuthFlow)) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/fayda/sign-in',
        builder: (_, __) => const FaydaSignInScreen(),
      ),
      GoRoute(path: '/fayda/otp', builder: (_, __) => const OtpScreen()),
      GoRoute(
        path: '/fayda/verify',
        builder: (_, __) => const FaydaVerificationScreen(),
      ),
      GoRoute(path: '/login', builder: (_, __) => const PhoneLoginScreen()),
      GoRoute(path: '/otp', builder: (_, __) => const OtpScreen()),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/wallet', builder: (_, __) => const WalletScreen()),
          GoRoute(
            path: '/services',
            builder: (_, __) => const ServicesScreen(),
          ),
          GoRoute(
            path: '/messages',
            builder: (_, __) => const MessagesScreen(),
          ),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
      GoRoute(path: '/scan', builder: (_, __) => const QrScanScreen()),
      GoRoute(
        path: '/pay/confirm',
        builder: (_, __) => const MerchantPaymentScreen(),
      ),
      GoRoute(
        path: '/pay/success',
        builder: (_, __) => const PaymentSuccessScreen(),
      ),
      GoRoute(
        path: '/pay/failed',
        builder: (_, __) => const PaymentFailedScreen(),
      ),
      GoRoute(path: '/send', builder: (_, __) => const SendMoneyScreen()),
      GoRoute(
        path: '/send/confirm',
        builder: (_, __) => const SendConfirmScreen(),
      ),
      GoRoute(
        path: '/send/success',
        builder: (_, __) => const PaymentSuccessScreen(isSendFlow: true),
      ),
      GoRoute(path: '/receive', builder: (_, __) => const ReceiveScreen()),
      GoRoute(
        path: '/transactions',
        builder: (_, __) => const TransactionHistoryScreen(),
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (_, state) =>
            TransactionDetailScreen(transactionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/merchants',
        builder: (_, __) => const MerchantDiscoveryScreen(),
      ),
      GoRoute(path: '/kyc', builder: (_, __) => const KycScreen()),
      GoRoute(
        path: '/fayda/details',
        builder: (_, __) => const FaydaVerificationDetailScreen(),
      ),
      GoRoute(path: '/admin', builder: (_, __) => const AdminPreviewScreen()),
      GoRoute(
        path: '/mini-apps/food',
        builder: (_, __) => const FoodMiniAppScreen(),
      ),
      GoRoute(
        path: '/mini-apps/bills',
        builder: (_, __) => const BillsMiniAppScreen(),
      ),
      GoRoute(
        path: '/mini-apps/store',
        builder: (_, __) => const StoreMiniAppScreen(),
      ),
      GoRoute(
        path: '/mini-apps/web/:id',
        builder: (_, state) =>
            MiniAppWebViewScreen(miniAppId: state.pathParameters['id']!),
      ),
    ],
  );
});
