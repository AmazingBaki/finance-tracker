import 'package:finance_tracker_mobile/features/onboarding/onboarding_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OnboardingController', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('is incomplete on the first launch', () async {
      final controller = OnboardingController();

      await controller.initialize();

      expect(controller.isInitialized, isTrue);
      expect(controller.isCompleted, isFalse);
    });

    test('complete updates state and persists it', () async {
      final controller = OnboardingController();
      await controller.initialize();

      await controller.complete();

      expect(controller.isCompleted, isTrue);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('onboarding_v1_completed'), isTrue);
    });

    test('restores completed state', () async {
      SharedPreferences.setMockInitialValues({'onboarding_v1_completed': true});
      final controller = OnboardingController();

      await controller.initialize();

      expect(controller.isCompleted, isTrue);
    });
  });
}
