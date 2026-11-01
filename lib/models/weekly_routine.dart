class WeeklyRoutineDay {
  final int dayIndex; // 0 = Domingo, 1 = Segunda, ..., 6 = Sábado
  final String title; // Ex: "Treino A - Peito", "Corrida 5K", "Descanso"
  final String type; // 'rest', 'gym', 'cardio', 'custom'
  final String? gymSheetId; // Se tipo for 'gym', o ID da ficha
  final String?
  cardioType; // Se tipo for 'cardio', o tipo ('run', 'walk', 'bike', 'plank', 'jumprope', 'pushup')
  final int? targetMinutes;
  final double? targetKm;
  final String? notes;
  final String? planTitle; // Nome do plano de treino (cardio) vinculado
  final int? planWeekIndex;
  final int? planSessionIndex;

  WeeklyRoutineDay({
    required this.dayIndex,
    required this.title,
    required this.type,
    this.gymSheetId,
    this.cardioType,
    this.targetMinutes,
    this.targetKm,
    this.notes,
    this.planTitle,
    this.planWeekIndex,
    this.planSessionIndex,
  });

  Map<String, dynamic> toJson() => {
    'dayIndex': dayIndex,
    'title': title,
    'type': type,
    'gymSheetId': gymSheetId,
    'cardioType': cardioType,
    'targetMinutes': targetMinutes,
    'targetKm': targetKm,
    'notes': notes,
    'planTitle': planTitle,
    'planWeekIndex': planWeekIndex,
    'planSessionIndex': planSessionIndex,
  };

  factory WeeklyRoutineDay.fromJson(Map<String, dynamic> json) =>
      WeeklyRoutineDay(
        dayIndex: (json['dayIndex'] as num?)?.toInt() ?? 0,
        title: (json['title'] ?? json['focus'] ?? 'Treino').toString(),
        type: (json['type'] ??
                ((json['isRestDay'] == true) ? 'rest' : 'custom'))
            .toString(),
        gymSheetId: json['gymSheetId'] as String?,
        cardioType: json['cardioType'] as String?,
        targetMinutes: (json['targetMinutes'] as num?)?.toInt(),
        targetKm: json['targetKm'] != null
            ? (json['targetKm'] as num).toDouble()
            : null,
        notes: json['notes'] as String?,
        planTitle: json['planTitle'] as String?,
        planWeekIndex: (json['planWeekIndex'] as num?)?.toInt(),
        planSessionIndex: (json['planSessionIndex'] as num?)?.toInt(),
      );
}
