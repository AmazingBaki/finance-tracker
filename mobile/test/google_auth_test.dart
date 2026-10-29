import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:finance_tracker_mobile/core/api/api_client.dart';
import 'package:finance_tracker_mobile/features/auth/auth_controller.dart';
import 'package:finance_tracker_mobile/features/auth/auth_repository.dart';
import 'package:finance_tracker_mobile/models/user.dart';

class FakeGoogleSignInAccount extends Fake implements GoogleSignInAccount {
  @override
  final String id = 'google-sub-12345';
  @override
  final String email = 'tester@gmail.com';
  @override
  final String displayName = 'Google Tester';
  @override
  final String? photoUrl = null;
  @override
  GoogleSignInAuthentication get authentication =>
      FakeGoogleSignInAuthentication();
}

class FakeGoogleSignInAuthentication extends Fake
    implements GoogleSignInAuthentication {
  @override
  final String? idToken = 'mock_id_token_xyz';
}

class FakeGoogleSignIn extends Fake implements GoogleSignIn {
  FakeGoogleSignIn({this.returnAccount = true, this.shouldThrow = false});

  final bool returnAccount;
  final bool shouldThrow;

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const <String>[],
  }) async {
    if (shouldThrow) {
      throw Exception('Google Play Services unavailable');
    }
    if (!returnAccount) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    }
    return FakeGoogleSignInAccount();
  }
}

class MockAuthRepository extends Fake implements AuthRepository {
  bool loginCalled = false;
  String? passedIdToken;
  String? passedEmail;
  bool shouldThrow = false;

  @override
  Future<User> loginWithGoogle({
    required String idToken,
    String? serverAuthCode,
    String? email,
    String? name,
    String? googleId,
  }) async {
    if (shouldThrow) {
      throw Exception('Server 500 error');
    }
    loginCalled = true;
    passedIdToken = idToken;
    passedEmail = email;
    return User(
      id: 'user-google-1',
      name: name ?? 'Google Tester',
      email: email ?? 'tester@gmail.com',
    );
  }
}

class MockApiClient extends Fake implements ApiClient {
  @override
  Stream<void> get unauthorized => const Stream.empty();
}

void main() {
  group('Google Auth Controller Tests', () {
    late MockAuthRepository repository;
    late MockApiClient apiClient;
    late AuthController controller;

    setUp(() {
      repository = MockAuthRepository();
      apiClient = MockApiClient();
      controller = AuthController(repository, apiClient);
    });

    test(
      'successful Google sign in logs in user and sets authenticated status',
      () async {
        final fakeGoogle = FakeGoogleSignIn(returnAccount: true);

        final result = await controller.signInWithGoogle(
          customGoogleSignIn: fakeGoogle,
        );

        expect(result, isTrue);
        expect(controller.isAuthenticated, isTrue);
        expect(controller.status, AuthStatus.authenticated);
        expect(controller.user?.email, 'tester@gmail.com');
        expect(repository.loginCalled, isTrue);
        expect(repository.passedIdToken, 'mock_id_token_xyz');
        expect(controller.isSubmitting, isFalse);
        expect(controller.errorMessage, isNull);
      },
    );

    test('cancelled Google sign in does not throw, does not freeze, and leaves unauthenticated', () async {
      final fakeGoogle = FakeGoogleSignIn(returnAccount: false);

      final result = await controller.signInWithGoogle(
        customGoogleSignIn: fakeGoogle,
      );

      expect(result, isFalse);
      expect(controller.isAuthenticated, isFalse);
      expect(repository.loginCalled, isFalse);
      expect(controller.isSubmitting, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test(
      'error during Google sign in sets errorMessage and isSubmitting to false',
      () async {
        final fakeGoogle = FakeGoogleSignIn(shouldThrow: true);

        final result = await controller.signInWithGoogle(
          customGoogleSignIn: fakeGoogle,
        );

        expect(result, isFalse);
        expect(controller.isAuthenticated, isFalse);
        expect(controller.isSubmitting, isFalse);
        expect(
          controller.errorMessage,
          contains('Google Play Services unavailable'),
        );
      },
    );
  });
}
