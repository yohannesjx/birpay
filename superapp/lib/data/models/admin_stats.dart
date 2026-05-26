class MockAdminStats {
  const MockAdminStats({
    required this.totalUsers,
    required this.totalMerchants,
    required this.transactionVolume,
    required this.pendingKyc,
    required this.riskFlags,
    required this.pendingMiniAppApprovals,
  });

  final int totalUsers;
  final int totalMerchants;
  final double transactionVolume;
  final int pendingKyc;
  final int riskFlags;
  final int pendingMiniAppApprovals;
}

class MockRiskFlag {
  const MockRiskFlag({
    required this.id,
    required this.title,
    required this.severity,
    required this.timestamp,
  });

  final String id;
  final String title;
  final String severity;
  final DateTime timestamp;
}
