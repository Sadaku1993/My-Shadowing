import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/material_save_service.dart';
import '../data/reference_process_api_service.dart';
import 'library_provider.dart';

final referenceProcessApiServiceProvider =
    Provider<ReferenceProcessApiService>(
  (ref) => ReferenceProcessApiService(),
);

final materialSaveServiceProvider = Provider<MaterialSaveService>(
  (ref) => MaterialSaveService(),
);

final addMaterialProvider =
    NotifierProvider<AddMaterialNotifier, AddMaterialState>(
  AddMaterialNotifier.new,
);

enum AddMaterialStatus {
  idle,
  uploading,
  processing,
  downloading,
  saving,
  completed,
  error,
  cancelled,
}

class AddMaterialState {
  const AddMaterialState({
    this.status = AddMaterialStatus.idle,
    this.uploadProgress = 0,
    this.downloadProgress = 0,
    this.error,
    this.warning,
  });

  final AddMaterialStatus status;
  final double uploadProgress;
  final double downloadProgress;
  final String? error;
  final String? warning;
}

class AddMaterialNotifier extends Notifier<AddMaterialState> {
  CancelToken? _cancelToken;

  @override
  AddMaterialState build() => const AddMaterialState();

  Future<void> process(String sourceAudioPath, String title) async {
    _cancelToken = CancelToken();
    state = const AddMaterialState(status: AddMaterialStatus.uploading);
    try {
      final api = ref.read(referenceProcessApiServiceProvider);
      final response = await api.processReferenceAudio(
        sourceAudioPath,
        cancelToken: _cancelToken,
        onSendProgress: (sent, total) {
          if (total <= 0) {
            return;
          }
          final progress = sent / total;
          state = AddMaterialState(
            status: progress >= 1
                ? AddMaterialStatus.processing
                : AddMaterialStatus.uploading,
            uploadProgress: progress,
          );
        },
      );
      state = const AddMaterialState(status: AddMaterialStatus.downloading);
      final segmentAudio = <int, Uint8List>{};
      for (final segment in response.segments) {
        segmentAudio[segment.segmentIndex] = await api.downloadSegment(
          segment.audioDownloadUrl,
          cancelToken: _cancelToken,
          onReceiveProgress: (received, total) {
            if (total <= 0) {
              return;
            }
            state = AddMaterialState(
              status: AddMaterialStatus.downloading,
              downloadProgress: received / total,
            );
          },
        );
      }
      state = const AddMaterialState(status: AddMaterialStatus.saving);
      final material = await ref.read(materialSaveServiceProvider).saveReferenceProcess(
        sourceAudioPath: sourceAudioPath,
        title: title,
        response: response,
        segmentAudio: segmentAudio,
      );
      try {
        await ref.read(libraryMaterialsProvider.notifier).add(material);
      } catch (_) {
        await ref.read(materialSaveServiceProvider).deleteMaterial(material);
        rethrow;
      }
      try {
        await api.deleteProcess(response.processId);
        state = const AddMaterialState(status: AddMaterialStatus.completed);
      } on ReferenceProcessApiException catch (error) {
        state = AddMaterialState(
          status: AddMaterialStatus.completed,
          warning:
              '教材保存完了。backend一時ファイル削除に失敗しました。${error.message} '
              '24時間後に自動削除されます。',
        );
      }
    } on ReferenceProcessApiException catch (error) {
      state = AddMaterialState(
        status: error.message == '処理をキャンセルしました'
            ? AddMaterialStatus.cancelled
            : AddMaterialStatus.error,
        error: error.message,
      );
    } catch (error) {
      state = AddMaterialState(
        status: AddMaterialStatus.error,
        error: error.toString(),
      );
    } finally {
      _cancelToken = null;
    }
  }

  void cancel() {
    _cancelToken?.cancel('処理をキャンセルしました');
  }
}
