import 'package:finance_tracker_mobile/features/finance/transaction_template.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'transaction templates are isolated by user and can be deleted',
    () async {
      const store = TransactionTemplateStore();

      final template = await store.save(
        userId: 'user-1',
        name: 'Обед',
        type: 'expense',
        amount: 350,
        accountId: 'account-1',
        categoryId: 'category-1',
        description: 'Бизнес-ланч',
      );

      final firstUserTemplates = await store.load('user-1');
      final secondUserTemplates = await store.load('user-2');

      expect(firstUserTemplates, hasLength(1));
      expect(firstUserTemplates.single.name, 'Обед');
      expect(firstUserTemplates.single.amount, 350);
      expect(secondUserTemplates, isEmpty);

      await store.delete('user-1', template.id);
      expect(await store.load('user-1'), isEmpty);
    },
  );
}
