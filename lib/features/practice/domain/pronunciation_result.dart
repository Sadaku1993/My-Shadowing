class FeedbackPoint {
  const FeedbackPoint({
    required this.phrase,
    required this.category,
    required this.feedback,
    this.advice,
  });

  final String phrase;
  final String category;
  final String feedback;
  final String? advice;

  Map<String, Object?> toJson() => {
        'phrase': phrase,
        'category': category,
        'feedback': feedback,
        'advice': advice,
      };

  factory FeedbackPoint.fromJson(Map<String, Object?> json) {
    return FeedbackPoint(
      phrase: json['phrase'] as String,
      category: json['category'] as String,
      feedback: json['feedback'] as String,
      advice: json['advice'] as String?,
    );
  }
}

class PronunciationResult {
  const PronunciationResult({
    required this.id,
    required this.recordingId,
    required this.materialId,
    required this.submittedAt,
    required this.overallScore,
    required this.pronunciationScore,
    required this.fluencyScore,
    required this.intonationScore,
    required this.feedback,
    required this.script,
    required this.goodPoints,
    required this.developmentPoints,
  });

  final String id;
  final String recordingId;
  final String materialId;
  final DateTime submittedAt;
  final int? overallScore;
  final int? pronunciationScore;
  final int? fluencyScore;
  final int? intonationScore;
  final String feedback;
  final String script;
  final List<FeedbackPoint> goodPoints;
  final List<FeedbackPoint> developmentPoints;

  Map<String, Object?> toJson() => {
        'id': id,
        'recordingId': recordingId,
        'materialId': materialId,
        'submittedAt': submittedAt.toIso8601String(),
        'overallScore': overallScore,
        'pronunciationScore': pronunciationScore,
        'fluencyScore': fluencyScore,
        'intonationScore': intonationScore,
        'feedback': feedback,
        'script': script,
        'goodPoints': goodPoints.map((point) => point.toJson()).toList(),
        'developmentPoints':
            developmentPoints.map((point) => point.toJson()).toList(),
      };

  factory PronunciationResult.fromJson(Map<String, Object?> json) {
    return PronunciationResult(
      id: json['id'] as String,
      recordingId: json['recordingId'] as String,
      materialId: json['materialId'] as String,
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      overallScore: json['overallScore'] as int?,
      pronunciationScore: json['pronunciationScore'] as int?,
      fluencyScore: json['fluencyScore'] as int?,
      intonationScore: json['intonationScore'] as int?,
      feedback: json['feedback'] as String,
      script: json['script'] as String,
      goodPoints: (json['goodPoints'] as List<dynamic>)
          .map((item) => FeedbackPoint.fromJson(
                Map<String, Object?>.from(item as Map<dynamic, dynamic>),
              ))
          .toList(growable: false),
      developmentPoints: (json['developmentPoints'] as List<dynamic>)
          .map((item) => FeedbackPoint.fromJson(
                Map<String, Object?>.from(item as Map<dynamic, dynamic>),
              ))
          .toList(growable: false),
    );
  }
}
