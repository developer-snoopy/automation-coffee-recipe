import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_recipe/data/local_coffee_backend.dart';
import 'package:coffee_recipe/domain/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'detailed feedback applies the same Bayesian shrinkage as Functions',
    () async {
      SharedPreferences.setMockInitialValues({});
      final backend = LocalCoffeeBackend(await SharedPreferences.getInstance());
      await backend.initialize();
      await backend.signIn(email: 'tester@example.com', password: 'password');
      final now = DateTime.utc(2026, 7, 15);
      final bean = CoffeeBean(
        id: 'bean',
        name: 'Test Bean',
        origin: 'Colombia',
        variety: 'Caturra',
        processingMethod: 'washed',
        roastLevel: 'medium',
        roastDate: now.subtract(const Duration(days: 10)),
        createdAt: now,
        updatedAt: now,
      );
      final requestId = await backend.createBrewRequest(
        BrewRequest(
          id: '',
          beanId: bean.id,
          beanSnapshot: bean,
          tastePreferenceSnapshot: const TasteVector.neutral(),
          status: BrewStatus.recommended,
          modelVersion: 'test',
          recommendedRecipe: const BrewRecipe(
            grindAmount: 18,
            waterTemperature: 90,
            brewTime: 210,
          ),
          predictedTaste: const TasteVector.neutral(),
          predictionUncertainty: 0.5,
          createdAt: now,
          recommendedAt: now,
        ),
      );

      await backend.submitFeedback(
        requestId,
        BrewFeedback(
          quickRating: QuickRating.up,
          followedRecipeExactly: true,
          detailedTaste: const TasteVector(
            balance: 5,
            aftertaste: 1,
            sweet: 4,
            acidity: 2,
            body: 3,
          ),
          feedbackAt: now,
        ),
      );

      final personalization = await backend.loadPersonalization();
      expect(personalization.feedbackCount, 1);
      expect(personalization.detailedFeedbackCount, 1);
      expect(personalization.acceptanceAlpha, 3);
      expect(personalization.acceptanceBeta, 2);
      expect(personalization.offset.balance, closeTo(2 / 6, 1e-12));
      expect(personalization.offset.aftertaste, closeTo(-2 / 6, 1e-12));

      final secondRequestId = await backend.createBrewRequest(
        BrewRequest(
          id: '',
          beanId: bean.id,
          beanSnapshot: bean,
          tastePreferenceSnapshot: const TasteVector.neutral(),
          status: BrewStatus.recommended,
          modelVersion: 'test',
          recommendedRecipe: const BrewRecipe(
            grindAmount: 18,
            waterTemperature: 90,
            brewTime: 210,
          ),
          predictedTaste: TasteVector(
            balance: 3 + personalization.offset.balance,
            aftertaste: 3 + personalization.offset.aftertaste,
            sweet: 3 + personalization.offset.sweet,
            acidity: 3 + personalization.offset.acidity,
            body: 3 + personalization.offset.body,
          ),
          predictionUncertainty: 0.5,
          createdAt: now,
          recommendedAt: now,
        ),
      );
      await backend.submitFeedback(
        secondRequestId,
        BrewFeedback(
          quickRating: QuickRating.up,
          followedRecipeExactly: true,
          detailedTaste: const TasteVector(
            balance: 5,
            aftertaste: 1,
            sweet: 4,
            acidity: 2,
            body: 3,
          ),
          feedbackAt: now,
        ),
      );
      final secondPersonalization = await backend.loadPersonalization();
      expect(secondPersonalization.offset.balance, closeTo(4 / 7, 1e-12));
      expect(secondPersonalization.offset.aftertaste, closeTo(-4 / 7, 1e-12));
      await backend.dispose();
    },
  );

  test('account deletion clears all local account data', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final backend = LocalCoffeeBackend(preferences);
    await backend.initialize();
    await backend.signIn(email: 'tester@example.com', password: 'password');

    expect(await backend.watchBeans().first, isNotEmpty);
    expect(backend.currentUser, isNotNull);

    await backend.deleteAccount();

    expect(backend.currentUser, isNull);
    expect(await backend.watchBeans().first, isEmpty);
    expect(await backend.watchTasteProfiles().first, isEmpty);
    expect(await backend.watchBrewRequests().first, isEmpty);
    expect((await backend.loadPersonalization()).feedbackCount, 0);
    expect(
      preferences.getKeys().where((key) => key.startsWith('demo.')),
      isEmpty,
    );
    await backend.dispose();
  });
}
