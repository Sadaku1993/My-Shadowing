class PracticeRecord {
  const PracticeRecord({
    required this.id,
    required this.materialId,
    required this.practicedAt,
    required this.durationMs,
    required this.repeatCount,
    this.courseIndex = 1,
  });

  final String id;
  final String materialId;
  final DateTime practicedAt;
  final int durationMs;
  final int repeatCount;
  final int courseIndex;

  Map<String, Object?> toJson() => {
        'id': id,
        'materialId': materialId,
        'practicedAt': practicedAt.toIso8601String(),
        'durationMs': durationMs,
        'repeatCount': repeatCount,
        'courseIndex': courseIndex,
      };

  factory PracticeRecord.fromJson(Map<String, Object?> json) {
    return PracticeRecord(
      id: json['id'] as String,
      materialId: json['materialId'] as String,
      practicedAt: DateTime.parse(json['practicedAt'] as String),
      durationMs: (json['durationMs'] as num).toInt(),
      repeatCount: (json['repeatCount'] as num).toInt(),
      courseIndex: (json['courseIndex'] as num?)?.toInt() ?? 1,
    );
  }
}
