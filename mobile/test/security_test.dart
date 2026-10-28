import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:finance_tracker_mobile/core/api/api_exception.dart';
import 'package:finance_tracker_mobile/features/security/security_controller.dart';
import 'package:finance_tracker_mobile/features/security/security_repository.dart';
import 'package:finance_tracker_mobile/models/session.dart';

// Fake secure storage for in-memory testing
class FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _map = {};

  @override
  Future<String?> read({
    required String key,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    return _map[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    if (value != null) {
      _map[key] = value;
    } else {
      _map.remove(key);
    }
  }

  @override
  Future<void> delete({
    required String key,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    _map.remove(key);
  }
}

// Mock repository
class MockSecurityRepository extends Fake implements SecurityRepository {
  bool shouldThrow = false;
  String lastCurrent = '';
  String lastNew = '';

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    if (shouldThrow) {
      throw const ApiException('Текущий пароль указан неверно');
    }
    lastCurrent = currentPassword;
    lastNew = newPassword;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Security Controller & Models Tests', () {
    late FakeSecureStorage storage;
    late SecurityController controller;

    setUp(() async {
      storage = FakeSecureStorage();
      controller = SecurityController(MockSecurityRepository(), storage);
      await controller.initialize();
    });

    test('Initial state: PIN not set, app unlocked', () {
      expect(controller.isPinSet, false);
      expect(controller.isAppLocked, false);
    });

    test('Setting PIN marks isPinSet and can verify PIN', () async {
      await controller.setPin('1234');
      expect(controller.isPinSet, true);

      // Verify wrong PIN
      final wrong = await controller.verifyPin('9999');
      expect(wrong, false);
      expect(controller.failedAttempts, 1);

      // Verify correct PIN
      final correct = await controller.verifyPin('1234');
      expect(correct, true);
      expect(controller.failedAttempts, 0);
      expect(controller.isAppLocked, false);
    });

    test('5 failed attempts triggers 30-second lockout', () async {
      await controller.setPin('5555');

      for (int i = 0; i < 4; i++) {
        final res = await controller.verifyPin('0000');
        expect(res, false);
        expect(controller.isLockedOut, false);
      }

      // 5th failed attempt
      final fifth = await controller.verifyPin('0000');
      expect(fifth, false);
      expect(controller.isLockedOut, true);
      expect(controller.lockoutSecondsRemaining, greaterThan(0));

      // During lockout, even correct PIN is rejected
      final blocked = await controller.verifyPin('5555');
      expect(blocked, false);
    });

    test('PIN lockout survives controller restart', () async {
      await controller.setPin('5555');
      for (var i = 0; i < 5; i++) {
        await controller.verifyPin('0000');
      }
      controller.dispose();

      controller = SecurityController(MockSecurityRepository(), storage);
      await controller.initialize();

      expect(controller.isLockedOut, true);
      expect(await controller.verifyPin('5555'), false);
    });

    test('Removing PIN clears hash and disables PIN protection', () async {
      await controller.setPin('7890');
      expect(controller.isPinSet, true);

      final removed = await controller.removePin('7890');
      expect(removed, true);
      expect(controller.isPinSet, false);
    });

    test('changePassword succeeds on valid passwords', () async {
      final mockRepo = MockSecurityRepository();
      final ctrl = SecurityController(mockRepo, storage);

      final ok = await ctrl.changePassword(
        currentPassword: 'old_password_123',
        newPassword: 'new_password_123',
        newPasswordConfirmation: 'new_password_123',
      );

      expect(ok, true);
      expect(mockRepo.lastCurrent, 'old_password_123');
      expect(mockRepo.lastNew, 'new_password_123');
      expect(ctrl.errorMessage, null);
    });

    test('changePassword sets errorMessage on error', () async {
      final mockRepo = MockSecurityRepository()..shouldThrow = true;
      final ctrl = SecurityController(mockRepo, storage);

      final ok = await ctrl.changePassword(
        currentPassword: 'wrong_password',
        newPassword: 'new_password_123',
        newPasswordConfirmation: 'new_password_123',
      );

      expect(ok, false);
      expect(ctrl.errorMessage, 'Текущий пароль указан неверно');
    });

    test('UserSession parses JSON correctly', () {
      final json = {
        'id': 'sess-1',
        'device_name': 'Pixel 8',
        'device_id': 'dev-123',
        'is_current': true,
        'created_at': '2026-10-26T10:00:00Z',
        'last_used_at': '2026-10-26T10:30:00Z',
      };

      final session = UserSession.fromJson(json);
      expect(session.id, 'sess-1');
      expect(session.deviceName, 'Pixel 8');
      expect(session.isCurrent, true);
      expect(session.deviceId, 'dev-123');
    });
  });
}
