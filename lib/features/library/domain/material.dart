class LearningMaterial {
  const LearningMaterial({
    required this.id,
    required this.title,
    required this.createdAt,
    String? sourceAudioPath,
    @Deprecated('Use sourceAudioPath instead')
    String? filePath,
    this.fullTextPath,
    this.subtitlePath,
    this.text,
    this.segments = const [],
    this.durationMs = 0,
    this.lastPracticedAt,
  }) : sourceAudioPath = sourceAudioPath ?? filePath ?? '';

  final String id;
  final String title;
  final String sourceAudioPath;
  final String? fullTextPath;
  final String? subtitlePath;
  final String? text;
  final List<ReferenceSegment> segments;
  final int durationMs;
  final DateTime createdAt;
  final DateTime? lastPracticedAt;

  @Deprecated('Use sourceAudioPath instead')
  String get filePath => sourceAudioPath;

  LearningMaterial copyWith({
    String? title,
    String? sourceAudioPath,
    String? fullTextPath,
    String? subtitlePath,
    String? text,
    List<ReferenceSegment>? segments,
    int? durationMs,
    DateTime? lastPracticedAt,
  }) {
    return LearningMaterial(
      id: id,
      title: title ?? this.title,
      sourceAudioPath: sourceAudioPath ?? this.sourceAudioPath,
      fullTextPath: fullTextPath ?? this.fullTextPath,
      subtitlePath: subtitlePath ?? this.subtitlePath,
      text: text ?? this.text,
      segments: segments ?? this.segments,
      durationMs: durationMs ?? this.durationMs,
      createdAt: createdAt,
      lastPracticedAt: lastPracticedAt ?? this.lastPracticedAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'sourceAudioPath': sourceAudioPath,
        'fullTextPath': fullTextPath,
        'subtitlePath': subtitlePath,
        'text': text,
        'segments': segments.map((segment) => segment.toJson()).toList(),
        'durationMs': durationMs,
        'createdAt': createdAt.toIso8601String(),
        'lastPracticedAt': lastPracticedAt?.toIso8601String(),
      };

  factory LearningMaterial.fromJson(Map<String, Object?> json) {
    return LearningMaterial(
      id: json['id'] as String,
      title: json['title'] as String,
      sourceAudioPath:
          (json['sourceAudioPath'] ?? json['filePath']) as String?,
      fullTextPath: json['fullTextPath'] as String?,
      subtitlePath: json['subtitlePath'] as String?,
      text: json['text'] as String?,
      segments: (json['segments'] as List<dynamic>? ?? const [])
          .map((item) => ReferenceSegment.fromJson(
                Map<String, Object?>.from(item as Map<dynamic, dynamic>),
              ))
          .toList(growable: false),
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastPracticedAt: json['lastPracticedAt'] == null
          ? null
          : DateTime.parse(json['lastPracticedAt'] as String),
    );
  }
}

class ReferenceSegment {
  const ReferenceSegment({
    required this.id,
    required this.materialId,
    required this.audioPath,
    required this.textPath,
    required this.startSec,
    required this.endSec,
    required this.reason,
    required this.text,
  });

  final String id;
  final String materialId;
  final String audioPath;
  final String textPath;
  final double startSec;
  final double endSec;
  final String reason;
  final String text;

  @Deprecated('Use audioPath instead')
  String get audioFilePath => audioPath;

  @Deprecated('Use textPath instead')
  String get textFilePath => textPath;

  Map<String, Object?> toJson() => {
        'id': id,
        'materialId': materialId,
        'audioPath': audioPath,
        'textPath': textPath,
        'startSec': startSec,
        'endSec': endSec,
        'reason': reason,
        'text': text,
      };

  factory ReferenceSegment.fromJson(Map<String, Object?> json) {
    return ReferenceSegment(
      id: json['id'] as String,
      materialId: json['materialId'] as String,
      audioPath:
          (json['audioPath'] ?? json['audioFilePath']) as String,
      textPath: (json['textPath'] ?? json['textFilePath']) as String,
      startSec: (json['startSec'] as num).toDouble(),
      endSec: (json['endSec'] as num).toDouble(),
      reason: json['reason'] as String,
      text: json['text'] as String,
    );
  }
}
