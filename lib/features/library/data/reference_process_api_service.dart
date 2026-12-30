import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/config/backend_config.dart';

class ReferenceProcessApiException implements Exception {
  const ReferenceProcessApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ReferenceProcessSegmentDto {
  const ReferenceProcessSegmentDto({
    required this.segmentIndex,
    required this.audioFilename,
    required this.textFilename,
    required this.audioDownloadUrl,
    required this.start,
    required this.end,
    required this.reason,
    required this.text,
  });

  final int segmentIndex;
  final String audioFilename;
  final String textFilename;
  final String audioDownloadUrl;
  final double start;
  final double end;
  final String reason;
  final String text;

  factory ReferenceProcessSegmentDto.fromJson(Map<String, dynamic> json) {
    return ReferenceProcessSegmentDto(
      segmentIndex: (json['segment_index'] as num).toInt(),
      audioFilename: json['audio_filename'] as String,
      textFilename: json['text_filename'] as String,
      audioDownloadUrl: json['audio_download_url'] as String,
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
      reason: json['reason'] as String,
      text: json['text'] as String,
    );
  }
}

class ReferenceProcessResponseDto {
  const ReferenceProcessResponseDto({
    required this.processId,
    required this.sourceFilename,
    required this.expiresAt,
    required this.segments,
  });

  final String processId;
  final String sourceFilename;
  final String expiresAt;
  final List<ReferenceProcessSegmentDto> segments;

  factory ReferenceProcessResponseDto.fromJson(Map<String, dynamic> json) {
    return ReferenceProcessResponseDto(
      processId: json['process_id'] as String,
      sourceFilename: json['source_filename'] as String,
      expiresAt: json['expires_at'] as String,
      segments: (json['segments'] as List<dynamic>)
          .map((item) =>
              ReferenceProcessSegmentDto.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class ReferenceProcessApiService {
  ReferenceProcessApiService({Dio? dio})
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

  Future<ReferenceProcessResponseDto> processReferenceAudio(
    String audioPath, {
    CancelToken? cancelToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final filename = audioPath.split('/').last;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/reference/process',
        data: FormData.fromMap({
          'audio_file': await MultipartFile.fromFile(
            audioPath,
            filename: filename,
          ),
        }),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );
      return ReferenceProcessResponseDto.fromJson(response.data!);
    } on DioException catch (error) {
      throw _mapError(error);
    } on FormatException catch (_) {
      throw const ReferenceProcessApiException(
        'backendから不正な処理結果を受信しました',
      );
    }
  }

  Future<Uint8List> downloadSegment(
    String url, {
    CancelToken? cancelToken,
    void Function(int received, int total)? onReceiveProgress,
  }) async {
    final downloadUrl =
        url.startsWith('http') ? url : '${BackendConfig.baseUrl}$url';
    try {
      final response = await _dio.get<List<int>>(
        downloadUrl,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  Future<void> deleteProcess(String processId) async {
    try {
      await _dio.delete('/api/v1/reference/process/$processId');
    } on DioException catch (error) {
      throw _mapError(error);
    }
  }

  ReferenceProcessApiException _mapError(DioException error) {
    final statusCode = error.response?.statusCode;
    if (error.type == DioExceptionType.cancel) {
      return const ReferenceProcessApiException('処理をキャンセルしました');
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ReferenceProcessApiException(
        '通信がタイムアウトしました。接続を確認してください',
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const ReferenceProcessApiException(
        'backendへ接続できません。URLとサーバー起動を確認してください',
      );
    }
    switch (statusCode) {
      case 400:
        return const ReferenceProcessApiException(
          '音声またはリクエスト内容を確認してください',
          statusCode: 400,
        );
      case 413:
        return const ReferenceProcessApiException(
          'ファイルサイズの上限を超えています',
          statusCode: 413,
        );
      case 415:
        return const ReferenceProcessApiException(
          'WAV / MP3 / M4Aの形式を確認してください',
          statusCode: 415,
        );
      case 422:
        return const ReferenceProcessApiException(
          '必須項目が不足しています。音声を再選択してください',
          statusCode: 422,
        );
      case 500:
        return const ReferenceProcessApiException(
          'backendの保存・分割処理に失敗しました',
          statusCode: 500,
        );
      case 502:
        return const ReferenceProcessApiException(
          'Geminiまたはbackend通信に失敗しました',
          statusCode: 502,
        );
      case 503:
        return const ReferenceProcessApiException(
          'Geminiまたはbackendが利用できません',
          statusCode: 503,
        );
      case 404:
        return const ReferenceProcessApiException(
          '処理結果が見つかりません。再処理してください',
          statusCode: 404,
        );
      case 410:
        return const ReferenceProcessApiException(
          '処理結果の期限が切れました。再処理してください',
          statusCode: 410,
        );
      default:
        return const ReferenceProcessApiException(
          'backendとの通信に失敗しました',
        );
    }
  }
}
