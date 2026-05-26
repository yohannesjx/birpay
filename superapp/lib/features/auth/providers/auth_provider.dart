import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/mock_data.dart';
import '../../../data/models/fayda_identity.dart';
import '../../../data/models/user.dart';

enum AuthStatus {
  unauthenticated,
  onboarding,
  faydaSignIn,
  phoneEntry,
  otpVerification,
  faydaVerification,
  authenticated,
}

enum AuthSignInMethod { none, phoneOnly, fayda }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.signInMethod = AuthSignInMethod.none,
    this.phone = '',
    this.faydaFin = '',
    this.otp = '',
    this.isLoading = false,
    this.error,
  });

  final AuthStatus status;
  final AuthSignInMethod signInMethod;
  final String phone;
  final String faydaFin;
  final String otp;
  final bool isLoading;
  final String? error;

  bool get isFaydaFlow => signInMethod == AuthSignInMethod.fayda;

  AuthState copyWith({
    AuthStatus? status,
    AuthSignInMethod? signInMethod,
    String? phone,
    String? faydaFin,
    String? otp,
    bool? isLoading,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      signInMethod: signInMethod ?? this.signInMethod,
      phone: phone ?? this.phone,
      faydaFin: faydaFin ?? this.faydaFin,
      otp: otp ?? this.otp,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  void completeSplash() {
    state = state.copyWith(status: AuthStatus.onboarding);
  }

  void completeOnboarding() {
    state = state.copyWith(status: AuthStatus.faydaSignIn);
  }

  void usePhoneOnlySignIn() {
    state = state.copyWith(
      status: AuthStatus.phoneEntry,
      signInMethod: AuthSignInMethod.phoneOnly,
      error: null,
    );
  }

  void setFaydaFin(String fin) {
    state = state.copyWith(faydaFin: fin.trim(), error: null);
  }

  Future<bool> submitFaydaSignIn({
    required String fin,
    required String phone,
  }) async {
    final normalizedFin = fin.trim().replaceAll(RegExp(r'\s'), '');
    if (normalizedFin.length < 8) {
      state = state.copyWith(
        error: 'Enter a valid Fayda ID or FIN (demo: 8+ characters)',
      );
      return false;
    }
    if (phone.trim().length < 9) {
      state = state.copyWith(error: 'Enter a valid Ethiopian phone number');
      return false;
    }
    state = state.copyWith(isLoading: true, error: null);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    state = state.copyWith(
      isLoading: false,
      signInMethod: AuthSignInMethod.fayda,
      faydaFin: normalizedFin,
      phone: phone.trim(),
      status: AuthStatus.otpVerification,
    );
    return true;
  }

  void setPhone(String phone) {
    state = state.copyWith(phone: phone, error: null);
  }

  Future<bool> submitPhone() async {
    if (state.phone.length < 9) {
      state = state.copyWith(error: 'Enter a valid Ethiopian phone number');
      return false;
    }
    state = state.copyWith(
      isLoading: true,
      error: null,
      signInMethod: AuthSignInMethod.phoneOnly,
    );
    await Future<void>.delayed(const Duration(milliseconds: 800));
    state = state.copyWith(
      isLoading: false,
      status: AuthStatus.otpVerification,
    );
    return true;
  }

  void setOtp(String otp) {
    state = state.copyWith(otp: otp, error: null);
  }

  Future<bool> verifyOtp() async {
    if (state.otp.length != 6) {
      state = state.copyWith(error: 'Enter the 6-digit code');
      return false;
    }
    state = state.copyWith(isLoading: true, error: null);
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (state.isFaydaFlow) {
      state = state.copyWith(
        isLoading: false,
        status: AuthStatus.faydaVerification,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        status: AuthStatus.authenticated,
      );
    }
    return true;
  }

  void completeFaydaVerification() {
    state = state.copyWith(status: AuthStatus.authenticated);
  }

  void logout() {
    state = const AuthState(status: AuthStatus.faydaSignIn);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(),
);

final currentUserProvider = Provider<MockUser>((ref) => MockData.user);

final faydaIdentityProvider = Provider<MockFaydaIdentity>(
  (ref) => MockData.faydaIdentity,
);
