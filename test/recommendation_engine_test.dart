import 'package:flutter_test/flutter_test.dart';

import 'package:coffee_recipe/domain/models.dart';
import 'package:coffee_recipe/services/recommendation_engine.dart';

void main() {
  const engine = RecommendationEngine();
  final now = DateTime.utc(2026, 7, 15);
  final bean = CoffeeBean(
    id: 'bean',
    name: 'Test Bean',
    origin: 'Colombia',
    variety: 'Caturra',
    processingMethod: 'washed',
    roastLevel: 'medium-dark',
    roastDate: DateTime.utc(2026, 7, 5),
    createdAt: now,
    updatedAt: now,
  );

  test('Dart feature encoding matches the shared model contract', () {
    final features = engine.encodeFeatures(
      bean,
      const BrewRecipe(grindAmount: 18, waterTemperature: 88, brewTime: 210),
      at: DateTime.utc(2026, 8, 4),
    );

    expect(features, hasLength(8));
    expect(features[0], 0.75);
    expect(features[1], closeTo(0.6843855045000988, 1e-12));
    expect(features.sublist(4), [0.5, 0.5, 0.5, 1 / 3]);
  });

  test('published packed Cholesky model can be loaded on-device', () {
    final model = GlobalModel.fromMap({
      'schemaVersion': 1,
      'modelVersion': 'v-test',
      'trainingPoints': [List<double>.filled(8, 0), List<double>.filled(8, 1)],
      'alpha': [List<double>.filled(5, 0), List<double>.filled(5, 0)],
      'outputMean': List<double>.filled(5, 0.5),
      'choleskyFactor': [1, 0, 1],
      'lengthScale': 0.35,
      'noise': 0.0025,
      'sampleCount': 42,
    });

    expect(model.isUsable, isTrue);
    expect(model.version, 'v-test');
    expect(model.trainingSampleCount, 42);
    expect(model.cholesky, [
      [1, 0],
      [0, 1],
    ]);
  });

  test('fallback recommendation stays inside safe brewing bounds', () {
    final recommendation = engine.recommend(
      bean: bean,
      target: const TasteVector(
        balance: 4,
        aftertaste: 4,
        sweet: 4.5,
        acidity: 3,
        body: 3.5,
      ),
      personalization: const PersonalizationState.empty(),
    );

    expect(recommendation.recipe.grindAmount, inInclusiveRange(14, 22));
    expect(recommendation.recipe.waterTemperature, inInclusiveRange(82, 94));
    expect(recommendation.recipe.brewTime, inInclusiveRange(150, 270));
    expect(
      recommendation.predictedTaste.values,
      everyElement(inInclusiveRange(1, 5)),
    );
    expect(recommendation.modelVersion, 'fallback-v1');
  });
}
