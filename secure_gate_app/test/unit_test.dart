import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_gate/core/network/api_exception.dart';
import 'package:secure_gate/core/utils/validators.dart';
import 'package:secure_gate/data/models/pre_registration.dart';
import 'package:secure_gate/data/models/security_alert.dart';
import 'package:secure_gate/data/models/vendor.dart';
import 'package:secure_gate/data/models/visitor.dart';

void main() {
  group('Section 15.1 Unit Tests', () {
    test('visitor status derivation', () {
      Visitor v(String s, {String? left, String? exit}) => Visitor.fromJson({
            'id': '1',
            'name': 'Elena Cross',
            'phone': '9876543210',
            'flat': 'A-101',
            'purpose': 'Personal Visit',
            'entry_time': '2026-11-19T10:00:00',
            'left_flat_time': left,
            'exit_time': exit,
            'status': s,
          });

      expect(v('active').visitorStatus, VisitorStatus.inside);
      expect(
        v('active', left: '2026-11-19T11:00:00').visitorStatus,
        VisitorStatus.leftFlat,
      );
      expect(v('exited').visitorStatus, VisitorStatus.exited);
      expect(
        v('active', exit: '2026-11-19T11:30:00').visitorStatus,
        VisitorStatus.exited,
      );
    });

    test('trust score matches web formula', () {
      const none = Vendor(
        id: '1',
        name: 'V1',
        phone: '9876543210',
        category: 'Plumber',
        ratings: [],
        visits: 0,
        verified: false,
      );
      expect(calcTrust(none), 40);

      const top = Vendor(
        id: '2',
        name: 'V2',
        phone: '9876543210',
        category: 'Electrician',
        ratings: [5, 5, 5, 5],
        visits: 16,
        verified: true,
      );
      expect(calcTrust(top), 100);

      expect(trustLabel(95), 'Excellent');
      expect(trustLabel(75), 'Good');
      expect(trustLabel(55), 'Fair');
      expect(trustLabel(35), 'Poor');
    });

    test('phone validator', () {
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('98765'), isNotNull);
      expect(Validators.phone('98765abcde'), isNotNull);
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone(null), isNotNull);
    });

    test('ApiException.from handles DioException and offline', () {
      final connErr = DioException(
        requestOptions: RequestOptions(path: '/visitors'),
        type: DioExceptionType.connectionError,
      );
      final apiExConn = ApiException.from(connErr);
      expect(apiExConn.offline, isTrue);

      final respErr = DioException(
        requestOptions: RequestOptions(path: '/login'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/login'),
          statusCode: 401,
          data: {'message': 'Invalid credentials'},
        ),
      );
      final apiExResp = ApiException.from(respErr);
      expect(apiExResp.offline, isFalse);
      expect(apiExResp.statusCode, 401);
      expect(apiExResp.message, 'Invalid credentials');
    });

    test('PreRegistration expiry check with 2-hour grace window', () {
      final now = DateTime.now();

      // 4 hours ago -> should be expired (> 2h grace)
      final fourHoursAgo = now.subtract(const Duration(hours: 4));
      final dateStrPast =
          "${fourHoursAgo.year}-${fourHoursAgo.month.toString().padLeft(2, '0')}-${fourHoursAgo.day.toString().padLeft(2, '0')}";
      final timeStrPast =
          "${fourHoursAgo.hour.toString().padLeft(2, '0')}:${fourHoursAgo.minute.toString().padLeft(2, '0')}";
      final expiredPass = PreRegistration(
        id: 'p1',
        name: 'Guest',
        phone: '9876543210',
        flat: 'A-101',
        date: dateStrPast,
        time: timeStrPast,
        otp: '123456',
        status: 'pending',
      );
      expect(expiredPass.isExpired, isTrue);

      // Future time -> should not be expired
      final inTwoHours = now.add(const Duration(hours: 2));
      final dateStrFuture =
          "${inTwoHours.year}-${inTwoHours.month.toString().padLeft(2, '0')}-${inTwoHours.day.toString().padLeft(2, '0')}";
      final timeStrFuture =
          "${inTwoHours.hour.toString().padLeft(2, '0')}:${inTwoHours.minute.toString().padLeft(2, '0')}";
      final activePass = PreRegistration(
        id: 'p2',
        name: 'Guest',
        phone: '9876543210',
        flat: 'A-101',
        date: dateStrFuture,
        time: timeStrFuture,
        otp: '123456',
        status: 'pending',
      );
      expect(activePass.isExpired, isFalse);
    });

    test('QR pass payload encodes and decodes properly', () {
      const entry = PreRegistration(
        id: 'pr_123',
        name: 'Guest',
        phone: '9876543210',
        flat: 'A-101',
        date: '2026-11-20',
        time: '18:00',
        otp: '482910',
      );

      final qrString = jsonEncode({
        't': 'sg1',
        'id': entry.id,
        'otp': entry.otp,
      });

      final decoded = jsonDecode(qrString) as Map<String, dynamic>;
      expect(decoded['t'], 'sg1');
      expect(decoded['id'], 'pr_123');
      expect(decoded['otp'], '482910');
    });

    test('SecurityAlert severity sorting prioritizes critical over high over medium', () {
      final alerts = [
        const SecurityAlert(
          type: 'FREQUENT_VISIT',
          severity: 'medium',
          message: 'Seen 3 times',
        ),
        const SecurityAlert(
          type: 'BLACKLISTED',
          severity: 'critical',
          message: 'Blacklisted visitor',
        ),
        const SecurityAlert(
          type: 'MULTI_FLAT',
          severity: 'high',
          message: 'Multiple flats',
        ),
      ];

      alerts.sort(SecurityAlert.compareSeverity);
      expect(alerts[0].severity, 'critical');
      expect(alerts[1].severity, 'high');
      expect(alerts[2].severity, 'medium');
    });
  });
}
