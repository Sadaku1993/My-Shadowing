class Recording {
  const Recording({
    required this.id,
    required this.materialId,
    required this.filePath,
    required this.durationMs,
    required this.createdAt,
  });

  final String id;
  final String materialId;
  final String filePath;
  final int durationMs;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
        'id': id,
        'materialId': materialId,
        'filePath': filePath,
        'durationMs': durationMs,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Recording.fromJson(Map<String, Object?> json) {
    return Recording(
      id: json['id'] as String,
      materialId: json['materialId'] as String,
      filePath: json['filePath'] as String,
      durationMs: (json['durationMs'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
