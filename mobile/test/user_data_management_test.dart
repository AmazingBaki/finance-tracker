import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker_mobile/core/api/api_client.dart';
import 'package:finance_tracker_mobile/features/auth/auth_controller.dart';
import 'package:finance_tracker_mobile/features/auth/auth_repository.dart';
import 'package:finance_tracker_mobile/models/user.dart';

class MockUserDataAuthRepository extends Fake implements AuthRepository {
  bool exportCalled = false;
  bool deleteCalled = false;
  String? passedPassword;
  String? passedConfirmation;
  bool shouldThrow = false;

  @override
  Future<Map<String, dynamic>> exportData() async {
    if (shouldThrow) {
      throw Exception('Export failed');
    }
    exportCalled = true;
    return {
      'user': {'email': 'test@example.com'},
      'accounts': [{'id': 'acc-1'}],
      'transactions': [{'id': 'tx-1'}],
    };
  }

  @override
  Future<void> deleteAccount({String? password, String? confirmation}) async {
    if (shouldThrow) {
      throw Exception('Delete failed: invalid password');
    }
    deleteCalled = true;
    passedPassword = password;
    passedConfirmation = confirmation;
  }
}

class MockUserDataApiClient extends Fake implements ApiClient {
  @override
  Stream<void> get unauthorized => const Stream.empty();
}

void main() {
  group('User Data Management Controller Tests', () {
    late MockUserDataAuthRepository repository;
    late MockUserDataApiClient apiClient;
    late AuthController controller;

    setUp(() {
      repository = MockUserDataAuthRepository();
      apiClient = MockUserDataApiClient();
      controller = AuthController(repository, apiClient);
      controller.user = const User(
        id: 'u-1',
        name: 'User 1',
        email: 'user1@example.com',
      );
      controller.status = AuthStatus.authenticated;
    });

    test('exportData returns user data and leaves authenticated', () async {
      final data = await controller.exportData();

      expect(repository.exportCalled, isTrue);
      expect(data, isNotNull);
      expect(data!['accounts'], isList);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.errorMessage, isNull);
    });

    test('exportData sets errorMessage on exception and returns null', () async {
      repository.shouldThrow = true;
      final data = await controller.exportData();

      expect(data, isNull);
      expect(controller.errorMessage, contains('Export failed'));
    });

    test('deleteAccount clears session and marks unauthenticated on success', () async {
      final success = await controller.deleteAccount(password: 'MyPassword123!');

      expect(success, isTrue);
      expect(repository.deleteCalled, isTrue);
      expect(repository.passedPassword, 'MyPassword123!');
      expect(controller.user, isNull);
      expect(controller.status, AuthStatus.unauthenticated);
      expect(controller.isAuthenticated, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('deleteAccount sets errorMessage and preserves state on failure', () async {
      repository.shouldThrow = true;
      final success = await controller.deleteAccount(password: 'WrongPassword');

      expect(success, isFalse);
      expect(controller.user, isNotNull);
      expect(controller.status, AuthStatus.authenticated);
      expect(controller.errorMessage, contains('Delete failed: invalid password'));
    });
  });
}
