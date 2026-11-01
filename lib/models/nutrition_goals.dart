import 'dart:math' as math;

enum NutritionGoal {
  recomposition('Recomposição', -250),
  weightLoss('Emagrecimento', -450),
  definition('Definição', -350),
  aggressiveCut('Cut acentuado', -600),
  hypertrophy('Hipertrofia', 250),
  maintenance('Manutenção', 0),
  performance('Performance', 100);

  final String label;
  final int calorieAdjustment;
  const NutritionGoal(this.label, this.calorieAdjustment);
}

enum NutritionSex {
  male('Masculino', 5),
  female('Feminino', -161);

  final String label;
  final int mifflinAdjustment;
  const NutritionSex(this.label, this.mifflinAdjustment);
}

/// The factor includes the user's exercise routine. Workouts are recorded for
/// context but never added a second time to the total expenditure.
enum NutritionActivity {
  sedentary('Sedentário', 1.2),
  light('Levemente ativo', 1.375),
  moderate('Moderadamente ativo', 1.55),
  high('Muito ativo', 1.725),
  athlete('Treinos intensos / atleta', 1.9);

  final String label;
  final double factor;
  const NutritionActivity(this.label, this.factor);
}

T _enumOr<T extends Enum>(List<T> values, dynamic raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

double? _finiteNumber(dynamic value) {
  if (value is num && value.isFinite) return value.toDouble();
  return null;
}

class NutritionProfile {
  final int age;
  final double heightCm;
  final double weightKg;
  final NutritionSex sex;
  final NutritionGoal goal;
  final NutritionActivity activity;
  final int strengthDays;
  final int strengthMinutes;
  final int runDays;
  final int runMinutes;
  final int? customCalories;
  final int? customWaterMl;

  const NutritionProfile({
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.sex,
    required this.goal,
    required this.activity,
    required this.strengthDays,
    required this.strengthMinutes,
    required this.runDays,
    required this.runMinutes,
    this.customCalories,
    this.customWaterMl,
  });

  /// Reference only; no personal data is written until the user saves it.
  static const obsidianReference = NutritionProfile(
    age: 31,
    heightCm: 163,
    weightKg: 82,
    sex: NutritionSex.male,
    goal: NutritionGoal.recomposition,
    activity: NutritionActivity.moderate,
    strengthDays: 4,
    strengthMinutes: 40,
    runDays: 2,
    runMinutes: 30,
  );

  NutritionProfile copyWith({double? weightKg}) => NutritionProfile(
    age: age,
    heightCm: heightCm,
    weightKg: weightKg ?? this.weightKg,
    sex: sex,
    goal: goal,
    activity: activity,
    strengthDays: strengthDays,
    strengthMinutes: strengthMinutes,
    runDays: runDays,
    runMinutes: runMinutes,
    customCalories: customCalories,
    customWaterMl: customWaterMl,
  );

  Map<String, dynamic> toJson() => {
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'sex': sex.name,
    'goal': goal.name,
    'activity': activity.name,
    'strengthDays': strengthDays,
    'strengthMinutes': strengthMinutes,
    'runDays': runDays,
    'runMinutes': runMinutes,
    'customCalories': customCalories,
    'customWaterMl': customWaterMl,
  };

  factory NutritionProfile.fromJson(Map<String, dynamic> json) {
    final reference = obsidianReference;
    return NutritionProfile(
      age: (json['age'] as num?)?.toInt() ?? reference.age,
      heightCm: _finiteNumber(json['heightCm']) ?? reference.heightCm,
      weightKg: _finiteNumber(json['weightKg']) ?? reference.weightKg,
      sex: _enumOr(NutritionSex.values, json['sex'], reference.sex),
      goal: _enumOr(NutritionGoal.values, json['goal'], reference.goal),
      activity: _enumOr(
        NutritionActivity.values,
        json['activity'],
        reference.activity,
      ),
      strengthDays: (json['strengthDays'] as num?)?.toInt() ?? 4,
      strengthMinutes: (json['strengthMinutes'] as num?)?.toInt() ?? 40,
      runDays: (json['runDays'] as num?)?.toInt() ?? 2,
      runMinutes: (json['runMinutes'] as num?)?.toInt() ?? 30,
      customCalories: (json['customCalories'] as num?)?.toInt(),
      customWaterMl: (json['customWaterMl'] as num?)?.toInt(),
    );
  }

  void validate() {
    if (age < 16 ||
        age > 110 ||
        heightCm < 100 ||
        heightCm > 250 ||
        weightKg < 25 ||
        weightKg > 400 ||
        strengthDays < 0 ||
        strengthDays > 7 ||
        runDays < 0 ||
        runDays > 7 ||
        strengthMinutes < 0 ||
        strengthMinutes > 300 ||
        runMinutes < 0 ||
        runMinutes > 300 ||
        (customCalories != null &&
            (customCalories! < 800 || customCalories! > 7000)) ||
        (customWaterMl != null &&
            (customWaterMl! < 500 || customWaterMl! > 8000))) {
      throw ArgumentError('Confira idade, medidas, rotina e metas informadas.');
    }
  }
}

class NutritionTargets {
  final double basalCalories;
  final double dailyExpenditure;
  final int calories;
  final int proteinGrams;
  final int fatGrams;
  final int carbsGrams;
  final int waterMl;

  const NutritionTargets({
    required this.basalCalories,
    required this.dailyExpenditure,
    required this.calories,
    required this.proteinGrams,
    required this.fatGrams,
    required this.carbsGrams,
    required this.waterMl,
  });

  factory NutritionTargets.fromProfile(NutritionProfile profile) {
    profile.validate();
    final basal =
        10 * profile.weightKg +
        6.25 * profile.heightCm -
        5 * profile.age +
        profile.sex.mifflinAdjustment;
    final expenditure = basal * profile.activity.factor;
    final estimatedCalories = expenditure + profile.goal.calorieAdjustment;
    // Round to nearest 10 kcal; optional manual target uses the exact input.
    final calories =
        profile.customCalories ?? (estimatedCalories / 10).round() * 10;
    final protein = (profile.weightKg * 2.1).round();
    final fat = (profile.weightKg * 1.0).round();
    final carbs = math.max(0, ((calories - protein * 4 - fat * 9) / 4).round());
    return NutritionTargets(
      basalCalories: basal,
      dailyExpenditure: expenditure,
      calories: calories,
      proteinGrams: protein,
      fatGrams: fat,
      carbsGrams: carbs,
      waterMl:
          profile.customWaterMl ?? (profile.weightKg * 35 / 50).round() * 50,
    );
  }
}

class BodyMeasurement {
  final String day;
  final double weightKg;
  final double? abdomenCm;
  final double? waistCm;
  final double? armCm;
  final double? forearmCm;
  final double? thighCm;
  final double? calfCm;
  final double? chestCm;
  final double? hipCm;
  final double? shoulderCm;
  final double? neckCm;
  final String note;

  const BodyMeasurement({
    required this.day,
    required this.weightKg,
    this.abdomenCm,
    this.waistCm,
    this.armCm,
    this.forearmCm,
    this.thighCm,
    this.calfCm,
    this.chestCm,
    this.hipCm,
    this.shoulderCm,
    this.neckCm,
    this.note = '',
  });

  /// Medidas de fita métrica na ordem exibida na interface.
  List<(String, double?)> get tapeMeasures => [
    ('Abdômen', abdomenCm),
    ('Cintura', waistCm),
    ('Peito', chestCm),
    ('Bíceps', armCm),
    ('Antebraço', forearmCm),
    ('Coxa', thighCm),
    ('Panturrilha', calfCm),
    ('Quadril', hipCm),
    ('Ombro', shoulderCm),
    ('Pescoço', neckCm),
  ];

  Map<String, dynamic> toJson() => {
    'day': day,
    'weightKg': weightKg,
    'abdomenCm': abdomenCm,
    'waistCm': waistCm,
    'armCm': armCm,
    'forearmCm': forearmCm,
    'thighCm': thighCm,
    'calfCm': calfCm,
    'chestCm': chestCm,
    'hipCm': hipCm,
    'shoulderCm': shoulderCm,
    'neckCm': neckCm,
    'note': note,
  };

  static BodyMeasurement? fromJson(Map<String, dynamic> json) {
    final day = json['day'];
    final weight = _finiteNumber(json['weightKg']);
    if (day is! String ||
        DateTime.tryParse(day) == null ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day) ||
        weight == null ||
        weight < 25 ||
        weight > 400) {
      return null;
    }
    return BodyMeasurement(
      day: day,
      weightKg: weight,
      abdomenCm: _finiteNumber(json['abdomenCm']),
      waistCm: _finiteNumber(json['waistCm']),
      armCm: _finiteNumber(json['armCm']),
      forearmCm: _finiteNumber(json['forearmCm']),
      thighCm: _finiteNumber(json['thighCm']),
      calfCm: _finiteNumber(json['calfCm']),
      chestCm: _finiteNumber(json['chestCm']),
      hipCm: _finiteNumber(json['hipCm']),
      shoulderCm: _finiteNumber(json['shoulderCm']),
      neckCm: _finiteNumber(json['neckCm']),
      note: (json['note'] as String?) ?? '',
    );
  }
}
