enum KycStatus { notStarted, pending, verified, rejected }

class MockUser {
  const MockUser({
    required this.id,
    required this.fullName,
    required this.fullNameAm,
    required this.phone,
    required this.email,
    required this.city,
    required this.avatarInitials,
    required this.kycStatus,
    required this.dailyLimit,
    required this.monthlyLimit,
    required this.dailyUsed,
    required this.memberSince,
  });

  final String id;
  final String fullName;
  final String fullNameAm;
  final String phone;
  final String email;
  final String city;
  final String avatarInitials;
  final KycStatus kycStatus;
  final double dailyLimit;
  final double monthlyLimit;
  final double dailyUsed;
  final DateTime memberSince;

  String get kycLabel => switch (kycStatus) {
    KycStatus.notStarted => 'Not started',
    KycStatus.pending => 'Under review',
    KycStatus.verified => 'Verified',
    KycStatus.rejected => 'Rejected',
  };
}
