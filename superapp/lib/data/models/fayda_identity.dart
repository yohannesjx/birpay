import 'user.dart';

/// Mock Fayda national digital ID linkage for Phase 0.
class MockFaydaIdentity {
  const MockFaydaIdentity({
    required this.faydaIdMasked,
    required this.faydaLinked,
    required this.kycStatus,
    required this.kycLevel,
    required this.verifiedName,
    required this.verifiedNameAm,
    required this.verifiedPhone,
    required this.verificationDate,
    required this.verificationReference,
  });

  final String faydaIdMasked;
  final bool faydaLinked;
  final KycStatus kycStatus;
  final String kycLevel;
  final String verifiedName;
  final String verifiedNameAm;
  final String verifiedPhone;
  final DateTime verificationDate;
  final String verificationReference;

  String get kycStatusLabel => switch (kycStatus) {
    KycStatus.notStarted => 'Not started',
    KycStatus.pending => 'Under review',
    KycStatus.verified => 'Verified',
    KycStatus.rejected => 'Rejected',
  };
}
