import 'package:fliplearnai/core/services/cloud_access.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CloudAccess', () {
    test('should_AllowSync_When_SignedInAndPremium', () {
      final access = CloudAccess()..update(userId: 'uid', isPremium: true);
      expect(access.syncUserId, 'uid');
    });

    test('should_BlockSync_When_NotPremium', () {
      final access = CloudAccess()..update(userId: 'uid', isPremium: false);
      expect(access.syncUserId, isNull);
    });

    test('should_BlockSync_When_SignedOut', () {
      final access = CloudAccess()..update(userId: null, isPremium: true);
      expect(access.syncUserId, isNull);
    });
  });
}
