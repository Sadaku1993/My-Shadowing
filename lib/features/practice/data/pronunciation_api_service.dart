import 'package:dio/dio.dart';

import '../../../core/config/backend_config.dart';

class PronunciationApiException implements Exception {
  const PronunciationApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class FeedbackPointDto {
  const FeedbackPointDto({
    required this.phrase,
    required this.category,
    required this.feedback,
    this.advice,
  });

  final String phrase;
  final String category;
  final String feedback;
  final String? advice;

  factory FeedbackPointDto.fromJson(Map<String, dynamic> json) {
    return FeedbackPointDto(
      phrase: json['phrase'] as String,
      category: json['category'] as String,
      feedback: json['feedback'] as String,
      advice: json['advice'] as String?,
    );
  }
}

class PronunciationResponseDto {
  const PronunciationResponseDto({
    required this.overallScore,
    required this.pronunciationScore,
    required this.fluencyScore,
    required this.intonationScore,
    required this.feedback,
    required this.script,
    required this.goodPoints,
    required this.developmentPoints,
  });

  final int? overallScore;
  final int? pronunciationScore;
  final int? fluencyScore;
  final int? intonationScore;
  final String feedback;
  final String script;
  final List<FeedbackPointDto> goodPoints;
  final List<FeedbackPointDto> developmentPoints;

  factory PronunciationResponseDto.fromJson(Map<String, dynamic> json) {
    return PronunciationResponseDto(
      overallScore: json['overall_score'] as int?,
      pronunciationScore: json['pronunciation_score'] as int?,
      fluencyScore: json['fluency_score'] as int?,
      intonationScore: json['intonation_score'] as int?,
      feedback: json['feedback'] as String,
      script: json['script'] as String,
      goodPoints: (json['good_points'] as List<dynamic>)
          .map((item) =>
              FeedbackPointDto.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      developmentPoints: (json['development_points'] as List<dynamic>)
          .map((item) =>
              FeedbackPointDto.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class PronunciationApiService {
  PronunciationApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: BackendConfig.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                sendTimeout: const Duration(minutes: 5),
                receiveTimeout: const Duration(minutes: 5),
              ),
            );

  final Dio _dio;

  Future<PronunciationResponseDto> evaluate({
    required String referenceText,
    required String referenceAudioPath,
    required String submittedAudioPath,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/pronunciation/evaluate',
        data: FormData.fromMap({
          'reference_text': referenceText,
          'reference_audio_file': await MultipartFile.fromFile(
            referenceAudioPath,
            filename: referenceAudioPath.split('/').last,
          ),
          'audio_file': await MultipartFile.fromFile(
            submittedAudioPath,
            filename: submittedAudioPath.split('/').last,
          ),
        }),
        cancelToken: cancelToken,
      );
      return PronunciationResponseDto.fromJson(response.data!);
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (error.type == DioExceptionType.cancel) {
        throw const PronunciationApiException('提出をキャンセルしました');
      }
      if (error.type == DioExceptionType.connectionError) {
        throw const PronunciationApiException(
          'backendへ接続できません。URLとサーバー起動を確認してください',
        );
      }
      if (statusCode == 503) {
        throw const PronunciationApiException(
          'Geminiまたはbackendが利用できません',
          statusCode: 503,
        );
      }
      if (statusCode == 502) {
        throw const PronunciationApiException(
          'Geminiまたはbackend通信に失敗しました',
          statusCode: 502,
        );
      }
      throw PronunciationApiException(
        '発音評価に失敗しました',
        statusCode: statusCode,
      );
    } on FormatException {
      throw const PronunciationApiException(
        'backendから不正な発音評価結果を受信しました',
      );
    }
  }
}
