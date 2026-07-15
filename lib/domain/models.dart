import 'dart:math' as math;

const tasteDimensionNames = <String>[
  'balance',
  'aftertaste',
  'sweet',
  'acidity',
  'body',
];

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.isAnonymous = false,
  });

  final String id;
  final String email;
  final String displayName;
  final bool isAnonymous;
}

class TasteVector {
  const TasteVector({
    required this.balance,
    required this.aftertaste,
    required this.sweet,
    required this.acidity,
    required this.body,
  });

  const TasteVector.neutral()
    : balance = 3,
      aftertaste = 3,
      sweet = 3,
      acidity = 3,
      body = 3;

  const TasteVector.zero()
    : balance = 0,
      aftertaste = 0,
      sweet = 0,
      acidity = 0,
      body = 0;

  factory TasteVector.fromMap(Map<String, Object?> map) {
    return TasteVector(
      balance: _number(map['balance'], 3),
      aftertaste: _number(map['aftertaste'], 3),
      sweet: _number(map['sweet'], 3),
      acidity: _number(map['acidity'], 3),
      body: _number(map['body'], 3),
    );
  }

  final double balance;
  final double aftertaste;
  final double sweet;
  final double acidity;
  final double body;

  List<double> get values => [balance, aftertaste, sweet, acidity, body];

  Map<String, double> toMap() => {
    'balance': balance,
    'aftertaste': aftertaste,
    'sweet': sweet,
    'acidity': acidity,
    'body': body,
  };

  TasteVector copyWith({
    double? balance,
    double? aftertaste,
    double? sweet,
    double? acidity,
    double? body,
  }) {
    return TasteVector(
      balance: balance ?? this.balance,
      aftertaste: aftertaste ?? this.aftertaste,
      sweet: sweet ?? this.sweet,
      acidity: acidity ?? this.acidity,
      body: body ?? this.body,
    );
  }

  TasteVector clamped([double minimum = 1, double maximum = 5]) {
    double clamp(double value) => value.clamp(minimum, maximum).toDouble();
    return TasteVector(
      balance: clamp(balance),
      aftertaste: clamp(aftertaste),
      sweet: clamp(sweet),
      acidity: clamp(acidity),
      body: clamp(body),
    );
  }

  TasteVector operator +(TasteVector other) {
    return TasteVector(
      balance: balance + other.balance,
      aftertaste: aftertaste + other.aftertaste,
      sweet: sweet + other.sweet,
      acidity: acidity + other.acidity,
      body: body + other.body,
    );
  }

  double squaredDistanceTo(TasteVector other) {
    var total = 0.0;
    for (var index = 0; index < values.length; index++) {
      total += math.pow(values[index] - other.values[index], 2).toDouble();
    }
    return total / values.length;
  }
}

class CoffeeBean {
  const CoffeeBean({
    required this.id,
    required this.name,
    required this.origin,
    required this.variety,
    required this.processingMethod,
    required this.roastLevel,
    required this.roastDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CoffeeBean.fromMap(String id, Map<String, Object?> map) {
    return CoffeeBean(
      id: id,
      name: map['name'] as String? ?? '이름 없는 원두',
      origin: map['origin'] as String? ?? '',
      variety: map['variety'] as String? ?? '',
      processingMethod: map['processingMethod'] as String? ?? 'washed',
      roastLevel: map['roastLevel'] as String? ?? 'medium',
      roastDate: _date(map['roastDate']),
      createdAt: _date(map['createdAt']),
      updatedAt: _date(map['updatedAt']),
    );
  }

  final String id;
  final String name;
  final String origin;
  final String variety;
  final String processingMethod;
  final String roastLevel;
  final DateTime roastDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => {
    'name': name,
    'origin': origin,
    'variety': variety,
    'processingMethod': processingMethod,
    'roastLevel': roastLevel,
    'roastDate': roastDate.toUtc().toIso8601String(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  CoffeeBean copyWith({
    String? id,
    String? name,
    String? origin,
    String? variety,
    String? processingMethod,
    String? roastLevel,
    DateTime? roastDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CoffeeBean(
      id: id ?? this.id,
      name: name ?? this.name,
      origin: origin ?? this.origin,
      variety: variety ?? this.variety,
      processingMethod: processingMethod ?? this.processingMethod,
      roastLevel: roastLevel ?? this.roastLevel,
      roastDate: roastDate ?? this.roastDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class TasteProfile {
  const TasteProfile({
    required this.id,
    required this.label,
    required this.taste,
    required this.isDefault,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TasteProfile.fromMap(String id, Map<String, Object?> map) {
    return TasteProfile(
      id: id,
      label: map['label'] as String? ?? '나의 취향',
      taste: TasteVector.fromMap(map),
      isDefault: map['isDefault'] as bool? ?? false,
      createdAt: _date(map['createdAt']),
      updatedAt: _date(map['updatedAt']),
    );
  }

  final String id;
  final String label;
  final TasteVector taste;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => {
    'label': label,
    ...taste.toMap(),
    'isDefault': isDefault,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  TasteProfile copyWith({
    String? id,
    String? label,
    TasteVector? taste,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TasteProfile(
      id: id ?? this.id,
      label: label ?? this.label,
      taste: taste ?? this.taste,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class BrewRecipe {
  const BrewRecipe({
    required this.grindAmount,
    required this.waterTemperature,
    required this.brewTime,
  });

  factory BrewRecipe.fromMap(Map<String, Object?> map) {
    return BrewRecipe(
      grindAmount: _number(map['grindAmount'], 18),
      waterTemperature: _number(map['waterTemperature'], 90),
      brewTime: _number(map['brewTime'], 210).round(),
    );
  }

  final double grindAmount;
  final double waterTemperature;
  final int brewTime;

  Map<String, Object> toMap() => {
    'grindAmount': grindAmount,
    'waterTemperature': waterTemperature,
    'brewTime': brewTime,
  };

  BrewRecipe copyWith({
    double? grindAmount,
    double? waterTemperature,
    int? brewTime,
  }) {
    return BrewRecipe(
      grindAmount: grindAmount ?? this.grindAmount,
      waterTemperature: waterTemperature ?? this.waterTemperature,
      brewTime: brewTime ?? this.brewTime,
    );
  }
}

enum BrewStatus { pending, recommended, brewing, completed }

enum QuickRating { up, down }

class BrewFeedback {
  const BrewFeedback({
    required this.quickRating,
    required this.followedRecipeExactly,
    required this.feedbackAt,
    this.actualRecipeUsed,
    this.detailedTaste,
  });

  factory BrewFeedback.fromMap(Map<String, Object?> map) {
    final actual = map['actualRecipeUsed'];
    final detailed = map['detailedTaste'];
    return BrewFeedback(
      quickRating: QuickRating.values.byName(
        map['quickRating'] as String? ?? QuickRating.up.name,
      ),
      followedRecipeExactly: map['followedRecipeExactly'] as bool? ?? true,
      actualRecipeUsed: actual is Map
          ? BrewRecipe.fromMap(Map<String, Object?>.from(actual))
          : null,
      detailedTaste: detailed is Map
          ? TasteVector.fromMap(Map<String, Object?>.from(detailed))
          : null,
      feedbackAt: _date(map['feedbackAt']),
    );
  }

  final QuickRating quickRating;
  final bool followedRecipeExactly;
  final BrewRecipe? actualRecipeUsed;
  final TasteVector? detailedTaste;
  final DateTime feedbackAt;

  Map<String, Object?> toMap() => {
    'quickRating': quickRating.name,
    'followedRecipeExactly': followedRecipeExactly,
    if (!followedRecipeExactly) 'actualRecipeUsed': actualRecipeUsed?.toMap(),
    if (detailedTaste != null) 'detailedTaste': detailedTaste!.toMap(),
    'feedbackAt': feedbackAt.toUtc().toIso8601String(),
  };
}

class BrewRequest {
  const BrewRequest({
    required this.id,
    required this.beanId,
    required this.beanSnapshot,
    required this.tastePreferenceSnapshot,
    required this.status,
    required this.modelVersion,
    required this.recommendedRecipe,
    required this.predictedTaste,
    required this.predictionUncertainty,
    required this.createdAt,
    required this.recommendedAt,
    this.brewingStartedAt,
    this.expectedFinishAt,
    this.feedback,
  });

  factory BrewRequest.fromMap(String id, Map<String, Object?> map) {
    final bean = Map<String, Object?>.from(
      map['beanSnapshot'] as Map? ?? const {},
    );
    final preference = Map<String, Object?>.from(
      map['tastePreferenceSnapshot'] as Map? ?? const {},
    );
    final recipe = Map<String, Object?>.from(
      map['recommendedRecipe'] as Map? ?? const {},
    );
    final predicted = Map<String, Object?>.from(
      map['predictedTaste'] as Map? ?? const {},
    );
    final hasFeedback = map['quickRating'] != null;
    return BrewRequest(
      id: id,
      beanId: map['beanId'] as String? ?? '',
      beanSnapshot: CoffeeBean.fromMap(map['beanId'] as String? ?? '', bean),
      tastePreferenceSnapshot: TasteVector.fromMap(preference),
      status: BrewStatus.values.byName(
        map['status'] as String? ?? BrewStatus.recommended.name,
      ),
      modelVersion: map['modelVersion'] as String? ?? 'fallback-v1',
      recommendedRecipe: BrewRecipe.fromMap(recipe),
      predictedTaste: TasteVector.fromMap(predicted),
      predictionUncertainty: _number(map['predictionUncertainty'], 0.75),
      createdAt: _date(map['createdAt']),
      recommendedAt: _date(map['recommendedAt']),
      brewingStartedAt: _optionalDate(map['brewingStartedAt']),
      expectedFinishAt: _optionalDate(map['expectedFinishAt']),
      feedback: hasFeedback ? BrewFeedback.fromMap(map) : null,
    );
  }

  final String id;
  final String beanId;
  final CoffeeBean beanSnapshot;
  final TasteVector tastePreferenceSnapshot;
  final BrewStatus status;
  final String modelVersion;
  final BrewRecipe recommendedRecipe;
  final TasteVector predictedTaste;
  final double predictionUncertainty;
  final DateTime createdAt;
  final DateTime recommendedAt;
  final DateTime? brewingStartedAt;
  final DateTime? expectedFinishAt;
  final BrewFeedback? feedback;

  Map<String, Object?> toMap() => {
    'beanId': beanId,
    'beanSnapshot': beanSnapshot.toMap(),
    'tastePreferenceSnapshot': tastePreferenceSnapshot.toMap(),
    'status': status.name,
    'modelVersion': modelVersion,
    'recommendedRecipe': recommendedRecipe.toMap(),
    'predictedTaste': predictedTaste.toMap(),
    'predictionUncertainty': predictionUncertainty,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'recommendedAt': recommendedAt.toUtc().toIso8601String(),
    if (brewingStartedAt != null)
      'brewingStartedAt': brewingStartedAt!.toUtc().toIso8601String(),
    if (expectedFinishAt != null)
      'expectedFinishAt': expectedFinishAt!.toUtc().toIso8601String(),
    if (feedback != null) ...feedback!.toMap(),
  };

  BrewRequest copyWith({
    String? id,
    BrewStatus? status,
    BrewFeedback? feedback,
    DateTime? brewingStartedAt,
    DateTime? expectedFinishAt,
  }) {
    return BrewRequest(
      id: id ?? this.id,
      beanId: beanId,
      beanSnapshot: beanSnapshot,
      tastePreferenceSnapshot: tastePreferenceSnapshot,
      status: status ?? this.status,
      modelVersion: modelVersion,
      recommendedRecipe: recommendedRecipe,
      predictedTaste: predictedTaste,
      predictionUncertainty: predictionUncertainty,
      createdAt: createdAt,
      recommendedAt: recommendedAt,
      brewingStartedAt: brewingStartedAt ?? this.brewingStartedAt,
      expectedFinishAt: expectedFinishAt ?? this.expectedFinishAt,
      feedback: feedback ?? this.feedback,
    );
  }
}

class PersonalizationState {
  const PersonalizationState({
    required this.offset,
    required this.feedbackCount,
    required this.detailedFeedbackCount,
    required this.acceptanceAlpha,
    required this.acceptanceBeta,
  });

  const PersonalizationState.empty()
    : offset = const TasteVector.zero(),
      feedbackCount = 0,
      detailedFeedbackCount = 0,
      acceptanceAlpha = 2,
      acceptanceBeta = 2;

  factory PersonalizationState.fromMap(Map<String, Object?> map) {
    final offset = map['offset'];
    return PersonalizationState(
      offset: offset is Map
          ? TasteVector.fromMap(Map<String, Object?>.from(offset))
          : const TasteVector.zero(),
      feedbackCount: _number(map['feedbackCount'], 0).round(),
      detailedFeedbackCount: _number(map['detailedFeedbackCount'], 0).round(),
      acceptanceAlpha: _number(map['acceptanceAlpha'], 2),
      acceptanceBeta: _number(map['acceptanceBeta'], 2),
    );
  }

  final TasteVector offset;
  final int feedbackCount;
  final int detailedFeedbackCount;
  final double acceptanceAlpha;
  final double acceptanceBeta;

  double get acceptanceRate =>
      acceptanceAlpha / (acceptanceAlpha + acceptanceBeta);
}

class GlobalModel {
  const GlobalModel({
    required this.version,
    required this.schemaVersion,
    required this.features,
    required this.alpha,
    required this.cholesky,
    required this.outputMean,
    required this.lengthScale,
    required this.noise,
    required this.trainingSampleCount,
  });

  factory GlobalModel.fromMap(Map<String, Object?> map) {
    List<List<double>> matrix(Object? value) {
      if (value is! List) return const [];
      return value
          .whereType<List>()
          .map(
            (row) => row
                .whereType<num>()
                .map((item) => item.toDouble())
                .toList(growable: false),
          )
          .toList(growable: false);
    }

    final features = matrix(map['trainingPoints'] ?? map['features']);
    var cholesky = matrix(map['cholesky']);
    final packed = (map['choleskyFactor'] as List? ?? const [])
        .whereType<num>()
        .map((value) => value.toDouble())
        .toList(growable: false);
    if (cholesky.isEmpty && packed.isNotEmpty) {
      cholesky = _unpackLowerTriangle(packed, features.length);
    }

    return GlobalModel(
      version:
          map['modelVersion'] as String? ??
          map['version'] as String? ??
          'unknown',
      schemaVersion: _number(map['schemaVersion'], 1).round(),
      features: features,
      alpha: matrix(map['alpha']),
      cholesky: cholesky,
      outputMean: (map['outputMean'] as List? ?? const [])
          .whereType<num>()
          .map((value) => value.toDouble())
          .toList(growable: false),
      lengthScale: _number(map['lengthScale'], 0.35),
      noise: _number(map['noise'], 0.08),
      trainingSampleCount: _number(
        map['sampleCount'] ?? map['trainingSampleCount'],
        0,
      ).round(),
    );
  }

  final String version;
  final int schemaVersion;
  final List<List<double>> features;
  final List<List<double>> alpha;
  final List<List<double>> cholesky;
  final List<double> outputMean;
  final double lengthScale;
  final double noise;
  final int trainingSampleCount;

  bool get isUsable =>
      schemaVersion == 1 &&
      features.isNotEmpty &&
      features.every((row) => row.length == 8) &&
      alpha.length == features.length &&
      alpha.every((row) => row.length == 5) &&
      cholesky.length == features.length &&
      cholesky.every((row) => row.length == features.length) &&
      outputMean.length == 5;
}

class Recommendation {
  const Recommendation({
    required this.recipe,
    required this.predictedTaste,
    required this.uncertainty,
    required this.modelVersion,
  });

  final BrewRecipe recipe;
  final TasteVector predictedTaste;
  final double uncertainty;
  final String modelVersion;
}

double _number(Object? value, double fallback) {
  return value is num ? value.toDouble() : fallback;
}

DateTime _date(Object? value) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.round(), isUtc: true);
  }
  return DateTime.now();
}

DateTime? _optionalDate(Object? value) {
  return value == null ? null : _date(value);
}

List<List<double>> _unpackLowerTriangle(List<double> packed, int dimension) {
  if (packed.length != dimension * (dimension + 1) ~/ 2) return const [];
  final result = List.generate(
    dimension,
    (_) => List<double>.filled(dimension, 0),
  );
  var index = 0;
  for (var row = 0; row < dimension; row++) {
    for (var column = 0; column <= row; column++) {
      result[row][column] = packed[index++];
    }
  }
  return result;
}
