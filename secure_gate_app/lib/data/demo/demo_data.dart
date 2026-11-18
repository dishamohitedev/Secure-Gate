import '../models/user.dart';
import '../models/visitor.dart';
import '../models/walkin_request.dart';
import '../models/pre_registration.dart';
import '../models/locker.dart';
import '../models/vendor.dart';
import '../models/security_alert.dart';
import '../models/emergency.dart';
import '../models/stats.dart';
import '../models/blacklist_item.dart';

class DemoData {
  static List<User> demoUsers = [
    const User(
      username: 'guard001',
      role: 'guard',
      name: 'Ravi Kumar',
      society: 'Green Valley',
    ),
    const User(
      username: 'guard002',
      role: 'guard',
      name: 'Suresh Patil',
      society: 'Green Valley',
    ),
    const User(
      username: 'resident_a101',
      role: 'resident',
      name: 'Priya Sharma',
      flat: 'A-101',
      society: 'Green Valley',
    ),
    const User(
      username: 'resident_b202',
      role: 'resident',
      name: 'Amit Patel',
      flat: 'B-202',
      society: 'Green Valley',
    ),
    const User(
      username: 'admin',
      role: 'admin',
      name: 'Society Admin',
      society: 'Green Valley',
    ),
  ];

  static List<Visitor> visitors = [
    Visitor(
      id: 'v001',
      name: 'Elena Cross',
      phone: '9876500111',
      flat: 'A-101',
      purpose: 'Personal Visit',
      entryTime:
          DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
      status: 'active',
      otp: '482910',
      addedBy: 'guard001',
    ),
    Visitor(
      id: 'v002',
      name: 'David Roy',
      phone: '9876500222',
      flat: 'B-202',
      purpose: 'Delivery',
      entryTime:
          DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      leftFlatTime:
          DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
      exitTime: DateTime.now().toIso8601String(),
      status: 'exited',
      otp: '391027',
      addedBy: 'guard001',
    ),
    Visitor(
      id: 'v003',
      name: 'Ramesh Nair',
      phone: '9876500111',
      flat: 'C-303',
      purpose: 'Repair',
      entryTime:
          DateTime.now().subtract(const Duration(minutes: 30)).toIso8601String(),
      status: 'active',
      otp: '847362',
      addedBy: 'guard001',
    ),
  ];

  static List<WalkinRequest> walkinQueue = [
    WalkinRequest(
      id: 'wq101',
      name: 'Karan Mehra',
      phone: '9876543210',
      flat: 'A-101',
      purpose: 'Courier Delivery',
      status: 'waiting',
      time: DateTime.now()
          .subtract(const Duration(minutes: 5))
          .toIso8601String(),
      addedBy: 'guard001',
    ),
    WalkinRequest(
      id: 'wq102',
      name: 'Sunita Rao',
      phone: '9822334455',
      flat: 'B-202',
      purpose: 'Guest',
      status: 'approved',
      time: DateTime.now()
          .subtract(const Duration(minutes: 15))
          .toIso8601String(),
      addedBy: 'guard001',
    ),
  ];

  static List<PreRegistration> preRegistrations = [
    PreRegistration(
      id: 'pr001',
      name: 'Vikram Mehta',
      phone: '9988776655',
      flat: 'A-101',
      date: DateTime.now().toIso8601String().substring(0, 10),
      time: '18:00',
      purpose: 'Dinner Guest',
      otp: '582910',
      status: 'pending',
      createdBy: 'resident_a101',
      createdAt: DateTime.now()
          .subtract(const Duration(hours: 2))
          .toIso8601String(),
    ),
    PreRegistration(
      id: 'pr002',
      name: 'Aakash Verma',
      phone: '9876543299',
      flat: 'A-101',
      date: DateTime.now().toIso8601String().substring(0, 10),
      time: '12:00',
      purpose: 'Laptop Repair',
      otp: '129482',
      status: 'used',
      createdBy: 'resident_a101',
      createdAt: DateTime.now()
          .subtract(const Duration(days: 1))
          .toIso8601String(),
    ),
  ];

  static List<Locker> lockers = [
    const Locker(id: 1, status: 'occupied', resident: 'A-101', code: '8492'),
    const Locker(id: 2, status: 'available'),
    const Locker(id: 3, status: 'available'),
    const Locker(id: 4, status: 'available'),
  ];

  static List<Vendor> vendors = [
    const Vendor(
      id: 'vnd001',
      name: 'QuickClean Water Services',
      phone: '9811223344',
      category: 'Water Delivery',
      badge: 'VND-001',
      verified: true,
      visits: 42,
      ratings: [5, 4, 5, 5, 4],
      lastSeen: 'Today',
      notes: 'Society approved 20L water cans',
      reviews: [
        VendorReview(
          id: 'vr1',
          vendorId: 'vnd001',
          stars: 5,
          comment: 'Always timely delivery to flat door.',
          byUser: 'resident_a101',
          byRole: 'resident',
          createdAt: '2026-11-10T10:00:00',
        ),
      ],
    ),
    const Vendor(
      id: 'vnd002',
      name: 'Sparkle Electric Works',
      phone: '9822331100',
      category: 'Electrician',
      badge: 'VND-002',
      verified: true,
      visits: 19,
      ratings: [4, 5, 4],
      lastSeen: 'Yesterday',
      notes: 'Certified wireman license',
    ),
    const Vendor(
      id: 'vnd003',
      name: 'FreshDaily Milk & Groceries',
      phone: '9844556677',
      category: 'Groceries',
      badge: 'VND-003',
      verified: false,
      visits: 8,
      ratings: [3, 4],
      lastSeen: '2 days ago',
    ),
  ];

  static List<SecurityAlert> alerts = [
    const SecurityAlert(
      type: 'MULTI_FLAT',
      severity: 'high',
      phone: '9876500111',
      flats: ['A-101', 'C-303'],
      message: 'Phone 9876500111 used across 2 flats: A-101, C-303',
    ),
  ];

  static List<Emergency> emergencies = [
    Emergency(
      id: 'em001',
      type: 'fire',
      description: 'Minor smoke observed near meter room B-wing.',
      triggeredBy: 'guard001',
      triggeredName: 'Ravi Kumar',
      triggeredFlat: 'Gate 1',
      role: 'guard',
      time: DateTime.now()
          .subtract(const Duration(minutes: 45))
          .toIso8601String(),
    ),
  ];

  static List<BlacklistItem> blacklist = [
    const BlacklistItem(
      id: 1,
      phone: '9999988888',
      reason: 'Theft attempt',
      addedBy: 'admin',
      date: '2025-01-15',
    ),
  ];

  static SocietyStats stats = const SocietyStats(
    todayCount: 2,
    activeCount: 2,
    totalCount: 3,
    alertCount: 1,
  );
}
