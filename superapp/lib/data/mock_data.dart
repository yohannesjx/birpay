import 'package:flutter/material.dart';

import '../core/constants/app_config.dart';
import 'models/models.dart';

/// Centralized mock data for Phase 0 prototype.
class MockData {
  MockData._();

  static final mockUser = MockUser(
    id: 'usr_001',
    fullName: 'Selamawit Bekele',
    fullNameAm: 'ሰላማዊት በቀለ',
    phone: '+251 91 234 5678',
    email: 'selamawit.b@email.et',
    city: 'Addis Ababa',
    avatarInitials: 'SB',
    kycStatus: KycStatus.verified,
    dailyLimit: 50000,
    monthlyLimit: 200000,
    dailyUsed: 3250,
    memberSince: DateTime(2024, 3, 15),
  );

  static MockUser get user => MockUser(
    id: mockUser.id,
    fullName: mockUser.fullName,
    fullNameAm: mockUser.fullNameAm,
    phone: mockUser.phone,
    email: mockUser.email,
    city: mockUser.city,
    avatarInitials: mockUser.avatarInitials,
    kycStatus: mockUser.kycStatus,
    dailyLimit: mockUser.dailyLimit,
    monthlyLimit: mockUser.monthlyLimit,
    dailyUsed: mockUser.dailyUsed,
    memberSince: mockUser.memberSince,
  );

  static final faydaIdentity = MockFaydaIdentity(
    faydaIdMasked: 'FAYDA-****-4821',
    faydaLinked: true,
    kycStatus: KycStatus.verified,
    kycLevel: 'Full KYC',
    verifiedName: mockUser.fullName,
    verifiedNameAm: mockUser.fullNameAm,
    verifiedPhone: mockUser.phone,
    verificationDate: DateTime(2024, 3, 16),
    verificationReference: 'FAYDA-BP-20240316-00942',
  );

  static const double walletBalance = 18450.75;
  static const int unreadNotifications = 3;
  static const int unreadMessages = 2;

  /// 12 services rendered as a 4-column × 3-row grid (mirrors reference layout).
  static const homeServices = [
    HomeServiceItem(
      id: 'pocket',
      label: 'Pocket',
      labelAm: 'ፖኬት',
      icon: Icons.account_balance_wallet_rounded,
      color: 0xFFE85D4C,
    ),
    HomeServiceItem(
      id: 'credit',
      label: 'BirCredit',
      labelAm: 'ብርክሬዲት',
      icon: Icons.credit_score_rounded,
      color: 0xFF2D6A9F,
    ),
    HomeServiceItem(
      id: 'send',
      label: 'Send',
      labelAm: 'ላክ',
      icon: Icons.send_rounded,
      color: 0xFF0B7A6E,
    ),
    HomeServiceItem(
      id: 'cardpay',
      label: 'Card Pay',
      labelAm: 'ካርድ ክፍያ',
      icon: Icons.credit_card_rounded,
      color: 0xFF744210,
    ),
    HomeServiceItem(
      id: 'birscore',
      label: 'BirScore',
      labelAm: 'ብርስኮር',
      icon: Icons.stars_rounded,
      color: 0xFF3182CE,
    ),
    HomeServiceItem(
      id: 'ecoet',
      label: 'Plant ET',
      labelAm: 'ዕፅዋት',
      icon: Icons.eco_rounded,
      color: 0xFF2F855A,
    ),
    HomeServiceItem(
      id: 'gov',
      label: 'City Gov',
      labelAm: 'ከተማ',
      icon: Icons.account_balance_rounded,
      color: 0xFF4A5568,
    ),
    HomeServiceItem(
      id: 'topup',
      label: 'Top-up',
      labelAm: 'ቶፕ-አፕ',
      icon: Icons.phone_android_rounded,
      color: 0xFFB7791F,
    ),
    HomeServiceItem(
      id: 'bills',
      label: 'Utilities',
      labelAm: 'አገልግሎቶች',
      icon: Icons.bolt_rounded,
      color: 0xFF1A6FA8,
    ),
    HomeServiceItem(
      id: 'health',
      label: 'Healthcare',
      labelAm: 'ጤና',
      icon: Icons.favorite_rounded,
      color: 0xFFE53E3E,
    ),
    HomeServiceItem(
      id: 'tickets',
      label: 'Festivals',
      labelAm: 'ፌስቲቫል',
      icon: Icons.confirmation_number_rounded,
      color: 0xFF805AD5,
    ),
    HomeServiceItem(
      id: 'more',
      label: 'More',
      labelAm: 'ተጨማሪ',
      icon: Icons.apps_rounded,
      color: 0xFF718096,
    ),
  ];

  static const discoverPlaces = [
    DiscoverPlace(
      id: 'meskel',
      title: 'Meskel Square',
      tag: 'Day Tour',
      colorValue: 0xFF1A4A6B,
    ),
    DiscoverPlace(
      id: 'entoto',
      title: 'Entoto Park',
      tag: 'Nature',
      colorValue: 0xFF1A5C2A,
    ),
    DiscoverPlace(
      id: 'merkato',
      title: 'Merkato',
      tag: 'Shopping',
      colorValue: 0xFF6B3A1A,
    ),
    DiscoverPlace(
      id: 'lalibela',
      title: 'Lalibela',
      tag: 'Themed Attraction',
      colorValue: 0xFF4A1A6B,
    ),
  ];

  static final promotions = [
    MockPromotion(
      id: 'promo_1',
      title: 'Bole cashback',
      subtitle: 'Pay at partner merchants in Bole',
      badge: '5% back',
      gradientStart: 0xFF0B5F5A,
      gradientEnd: 0xFF148F86,
      iconCodePoint: Icons.local_offer_rounded.codePoint,
    ),
    MockPromotion(
      id: 'promo_2',
      title: 'Ethio Telecom bills',
      subtitle: 'Zero fee on utility payments this week',
      badge: 'Free',
      gradientStart: 0xFF2D3748,
      gradientEnd: 0xFF4A5568,
      iconCodePoint: Icons.bolt_rounded.codePoint,
    ),
    MockPromotion(
      id: 'promo_3',
      title: 'Ride to Piassa',
      subtitle: 'Discounted rides downtown',
      badge: '15% off',
      gradientStart: 0xFF744210,
      gradientEnd: 0xFFB7791F,
      iconCodePoint: Icons.directions_car_rounded.codePoint,
    ),
  ];

  static final merchants = [
    MockMerchant(
      id: 'merch_1',
      name: 'Tomoca Coffee',
      nameAm: 'ቶሞካ ቡና',
      category: 'Café',
      distanceKm: 0.4,
      rating: 4.8,
      city: 'Addis Ababa',
      address: 'Wavel Street, Piassa',
      iconCodePoint: Icons.coffee_rounded.codePoint,
      colorValue: 0xFF6B4423,
      cashbackPercent: 3,
    ),
    MockMerchant(
      id: 'merch_2',
      name: 'Shola Market',
      nameAm: 'ሾላ ገበያ',
      category: 'Grocery',
      distanceKm: 1.2,
      rating: 4.5,
      city: 'Addis Ababa',
      address: 'Shola, Yeka',
      iconCodePoint: Icons.store_rounded.codePoint,
      colorValue: 0xFF0B7A6E,
      cashbackPercent: 2,
    ),
    MockMerchant(
      id: 'merch_3',
      name: 'Habesha Cultural Restaurant',
      nameAm: 'ሐበሻ ምግብ ቤት',
      category: 'Restaurant',
      distanceKm: 2.1,
      rating: 4.9,
      city: 'Addis Ababa',
      address: 'Bole Road',
      iconCodePoint: Icons.restaurant_rounded.codePoint,
      colorValue: 0xFFE85D4C,
      cashbackPercent: 5,
    ),
    MockMerchant(
      id: 'merch_4',
      name: 'Kazanchis Pharmacy',
      nameAm: 'ካዛንቺስ ፋርማሲ',
      category: 'Pharmacy',
      distanceKm: 0.8,
      rating: 4.6,
      city: 'Addis Ababa',
      address: 'Kazanchis',
      iconCodePoint: Icons.local_pharmacy_rounded.codePoint,
      colorValue: 0xFF3182CE,
    ),
  ];

  static final qrScanMerchant = merchants[0];

  static final contacts = [
    MockContact(
      id: 'c1',
      name: 'Dawit Alemayehu',
      nameAm: 'ዳዊት አለማየሁ',
      phone: '+251 91 111 2233',
      isOnBirPay: true,
      initials: 'DA',
    ),
    MockContact(
      id: 'c2',
      name: 'Hanna Girma',
      nameAm: 'ሐና ግርማ',
      phone: '+251 92 444 5566',
      isOnBirPay: true,
      initials: 'HG',
    ),
    MockContact(
      id: 'c3',
      name: 'Yonas Tadesse',
      nameAm: 'ዮናስ ታደሰ',
      phone: '+251 93 777 8899',
      isOnBirPay: true,
      initials: 'YT',
    ),
    MockContact(
      id: 'c4',
      name: 'Meron Assefa',
      nameAm: 'መሮን አሰፋ',
      phone: '+251 94 000 1122',
      isOnBirPay: false,
      initials: 'MA',
    ),
    MockContact(
      id: 'c5',
      name: 'Abel Mekonnen',
      nameAm: 'አቤል መኮንን',
      phone: '+251 91 555 6677',
      isOnBirPay: true,
      initials: 'AM',
    ),
  ];

  static List<MockTransaction> get transactions => [
    MockTransaction(
      id: 'txn_001',
      title: 'Tomoca Coffee',
      subtitle: 'QR payment · Piassa',
      amount: 185.50,
      isCredit: false,
      type: TransactionType.payment,
      status: TransactionStatus.completed,
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      reference: 'BP-20260526-001',
      merchantId: 'merch_1',
    ),
    MockTransaction(
      id: 'txn_002',
      title: 'Received from Dawit',
      subtitle: 'Transfer',
      amount: 500,
      isCredit: true,
      type: TransactionType.transfer,
      status: TransactionStatus.completed,
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      reference: 'BP-20260525-042',
      contactName: 'Dawit Alemayehu',
    ),
    MockTransaction(
      id: 'txn_003',
      title: 'Ethio Telecom',
      subtitle: 'Bill payment',
      amount: 450,
      isCredit: false,
      type: TransactionType.billPay,
      status: TransactionStatus.completed,
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      reference: 'BP-20260524-018',
    ),
    MockTransaction(
      id: 'txn_004',
      title: 'Wallet top-up',
      subtitle: 'CBE ·••• 4521',
      amount: 2000,
      isCredit: true,
      type: TransactionType.topUp,
      status: TransactionStatus.completed,
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      reference: 'BP-20260523-007',
    ),
    MockTransaction(
      id: 'txn_005',
      title: 'Shola Market',
      subtitle: 'QR payment · Yeka',
      amount: 1240,
      isCredit: false,
      type: TransactionType.payment,
      status: TransactionStatus.completed,
      timestamp: DateTime.now().subtract(const Duration(days: 4)),
      reference: 'BP-20260522-031',
      merchantId: 'merch_2',
    ),
    MockTransaction(
      id: 'txn_006',
      title: 'Sent to Hanna',
      subtitle: 'Transfer',
      amount: 300,
      isCredit: false,
      type: TransactionType.transfer,
      status: TransactionStatus.failed,
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
      reference: 'BP-20260521-099',
      contactName: 'Hanna Girma',
    ),
  ];

  static final bankCards = [
    const MockBankCard(
      id: 'card_1',
      bankName: 'Commercial Bank of Ethiopia',
      lastFour: '4521',
      cardType: 'Debit',
      isDefault: true,
      colorValue: 0xFF1A365D,
    ),
    const MockBankCard(
      id: 'card_2',
      bankName: 'Awash Bank',
      lastFour: '8834',
      cardType: 'Debit',
      isDefault: false,
      colorValue: 0xFF0B5F5A,
    ),
  ];

  static final miniApps = [
    MockMiniApp(
      id: 'mini_food',
      name: 'BirEats',
      nameAm: 'ብርኢትስ',
      description: 'Order food from local restaurants',
      iconCodePoint: Icons.restaurant_menu_rounded.codePoint,
      colorValue: 0xFFE85D4C,
      type: MiniAppType.native,
      routePath: '/mini-apps/food',
      isRecent: true,
    ),
    MockMiniApp(
      id: 'mini_bills',
      name: 'BirBills',
      nameAm: 'ብርቢልስ',
      description: 'Pay utility and telecom bills',
      iconCodePoint: Icons.receipt_long_rounded.codePoint,
      colorValue: 0xFF0B7A6E,
      type: MiniAppType.native,
      routePath: '/mini-apps/bills',
      isRecent: true,
    ),
    MockMiniApp(
      id: 'mini_store',
      name: 'BirShop',
      nameAm: 'ብርሾፕ',
      description: 'Shop from partner merchants',
      iconCodePoint: Icons.storefront_rounded.codePoint,
      colorValue: 0xFF7B4BB7,
      type: MiniAppType.native,
      routePath: '/mini-apps/store',
      isRecent: true,
    ),
    MockMiniApp(
      id: 'mini_ride',
      name: 'BirRide',
      nameAm: 'ብርራይድ',
      description: 'Book rides across the city',
      iconCodePoint: Icons.directions_car_rounded.codePoint,
      colorValue: 0xFF2D6A9F,
      type: MiniAppType.webPlaceholder,
      routePath: '/mini-apps/web/ride',
    ),
    MockMiniApp(
      id: 'mini_gov',
      name: 'e-Gov ET',
      nameAm: 'ኢ-መንግስት',
      description: 'Government services portal',
      iconCodePoint: Icons.account_balance_rounded.codePoint,
      colorValue: 0xFF4A5568,
      type: MiniAppType.webPlaceholder,
      routePath: '/mini-apps/web/gov',
    ),
  ];

  static final restaurants = [
    MockRestaurant(
      id: 'rest_1',
      name: '2000 Habesha',
      nameAm: '2000 ሐበሻ',
      cuisine: 'Ethiopian · Traditional',
      rating: 4.7,
      deliveryMinutes: 35,
      city: 'Addis Ababa',
      iconCodePoint: Icons.restaurant_rounded.codePoint,
      colorValue: 0xFFE85D4C,
      menu: [
        const MenuItem(
          id: 'm1',
          name: 'Doro Wat',
          nameAm: 'ዶሮ ወጥ',
          description: 'Spicy chicken stew with egg',
          price: 320,
          category: 'Main',
        ),
        const MenuItem(
          id: 'm2',
          name: 'Tibs',
          nameAm: 'ጥብስ',
          description: 'Sautéed beef with peppers',
          price: 280,
          category: 'Main',
        ),
        const MenuItem(
          id: 'm3',
          name: 'Shiro',
          nameAm: 'ሽሮ',
          description: 'Chickpea stew, vegan',
          price: 150,
          category: 'Main',
        ),
        const MenuItem(
          id: 'm4',
          name: 'Injera Combo',
          nameAm: 'እንጀራ ኮምቦ',
          description: 'Assorted dishes on injera',
          price: 450,
          category: 'Combo',
        ),
      ],
    ),
    MockRestaurant(
      id: 'rest_2',
      name: 'Sishu Burger',
      nameAm: 'ሲሹ ቡርገር',
      cuisine: 'Fast food · Burgers',
      rating: 4.5,
      deliveryMinutes: 25,
      city: 'Addis Ababa',
      iconCodePoint: Icons.lunch_dining_rounded.codePoint,
      colorValue: 0xFFD4A017,
      menu: [
        const MenuItem(
          id: 'm5',
          name: 'Classic Burger',
          nameAm: 'ክላሲክ ቡርገር',
          description: 'Beef patty, cheese, fries',
          price: 220,
          category: 'Main',
        ),
        const MenuItem(
          id: 'm6',
          name: 'Chicken Wrap',
          nameAm: 'ዶሮ ራፕ',
          description: 'Grilled chicken wrap',
          price: 180,
          category: 'Main',
        ),
      ],
    ),
  ];

  static final products = [
    MockProduct(
      id: 'prod_1',
      name: 'Ethiopian Coffee Beans',
      nameAm: 'የኢትዮጵያ ቡና',
      description: '500g premium Yirgacheffe roast',
      price: 450,
      merchantName: 'Tomoca Shop',
      category: 'Groceries',
      iconCodePoint: Icons.coffee_rounded.codePoint,
      colorValue: 0xFF6B4423,
    ),
    MockProduct(
      id: 'prod_2',
      name: 'Netela Scarf',
      nameAm: 'ነጠላ',
      description: 'Handwoven traditional scarf',
      price: 850,
      merchantName: 'Merkato Crafts',
      category: 'Fashion',
      iconCodePoint: Icons.checkroom_rounded.codePoint,
      colorValue: 0xFF7B4BB7,
    ),
    MockProduct(
      id: 'prod_3',
      name: 'Teff Flour 5kg',
      nameAm: 'ጤፍ ዱቄት',
      description: 'Organic teff for injera',
      price: 620,
      merchantName: 'Shola Market',
      category: 'Groceries',
      iconCodePoint: Icons.grain_rounded.codePoint,
      colorValue: 0xFF0B7A6E,
    ),
    MockProduct(
      id: 'prod_4',
      name: 'Smartphone Case',
      nameAm: 'ስማርትፎን ኬስ',
      description: 'Durable case for popular models',
      price: 350,
      merchantName: 'Bole Electronics',
      category: 'Electronics',
      iconCodePoint: Icons.phone_android_rounded.codePoint,
      colorValue: 0xFF2D6A9F,
    ),
  ];

  static final utilityProviders = [
    MockUtilityProvider(
      id: 'util_1',
      name: 'Ethio Telecom',
      nameAm: 'ኢትዮ ቴሌኮም',
      category: 'Telecom',
      iconCodePoint: Icons.phone_rounded.codePoint,
      colorValue: 0xFF3182CE,
      sampleAccountHint: '09XXXXXXXX',
    ),
    MockUtilityProvider(
      id: 'util_2',
      name: 'EEU — Electricity',
      nameAm: 'የኤሌክትሪክ ኃይል',
      category: 'Electricity',
      iconCodePoint: Icons.bolt_rounded.codePoint,
      colorValue: 0xFFD4A017,
      sampleAccountHint: 'Customer ID on bill',
    ),
    MockUtilityProvider(
      id: 'util_3',
      name: 'AAWSA Water',
      nameAm: 'የአዲስ አበባ ውሃ',
      category: 'Water',
      iconCodePoint: Icons.water_drop_rounded.codePoint,
      colorValue: 0xFF0B7A6E,
      sampleAccountHint: 'Account number',
    ),
  ];

  static const adminStats = MockAdminStats(
    totalUsers: 128450,
    totalMerchants: 3420,
    transactionVolume: 2450000000,
    pendingKyc: 1847,
    riskFlags: 23,
    pendingMiniAppApprovals: 7,
  );

  static final riskFlags = [
    MockRiskFlag(
      id: 'risk_1',
      title: 'Unusual transfer velocity — user #8821',
      severity: 'High',
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    MockRiskFlag(
      id: 'risk_2',
      title: 'Duplicate device login — merchant #441',
      severity: 'Medium',
      timestamp: DateTime.now().subtract(const Duration(hours: 4)),
    ),
    MockRiskFlag(
      id: 'risk_3',
      title: 'KYC document mismatch — user #12033',
      severity: 'Medium',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  static final mockMessages = [
    (
      'Support',
      'Your KYC was verified. Enjoy higher limits!',
      DateTime.now().subtract(const Duration(hours: 5)),
    ),
    (
      AppConfig.notificationSenderName,
      '5% cashback at Bole merchants this week',
      DateTime.now().subtract(const Duration(days: 1)),
    ),
    (
      'Dawit A.',
      'Thanks for the transfer!',
      DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];
}

class HomeServiceItem {
  const HomeServiceItem({
    required this.id,
    required this.label,
    required this.labelAm,
    required this.icon,
    required this.color,
  });

  final String id;
  final String label;
  final String labelAm;
  final IconData icon;
  final int color;
}

class DiscoverPlace {
  const DiscoverPlace({
    required this.id,
    required this.title,
    required this.tag,
    required this.colorValue,
  });

  final String id;
  final String title;
  final String tag;
  final int colorValue;
}
