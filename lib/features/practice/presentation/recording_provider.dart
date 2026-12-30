import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/recording_service.dart';

final recordingServiceProvider = Provider<RecordingService>((ref) {
  final service = RecordingService();
  ref.onDispose(() => service.dispose());
  return service;
});

final recordingProvider =
    AsyncNotifierProvider<RecordingNotifier, RecordingState>(
  RecordingNotifier.new,
);

enum RecordingStatus { idle, recording, stopped, error }

class RecordingState {
  const RecordingState({
    this.status = RecordingStatus.idle,
    this.path,
    this.error,
  });

  final RecordingStatus status;
  final String? path;
  final String? error;

  RecordingState copyWith({
    RecordingStatus? status,
    String? path,
    String? error,
  }) {
    return RecordingState(
      status: status ?? this.status,
      path: path ?? this.path,
      error: error,
    );
  }
}

class RecordingNotifier extends AsyncNotifier<RecordingState> {
  @override
  Future<RecordingState> build() async => const RecordingState();

  Future<void> start(String path) async {
    state = const AsyncLoading();
    try {
      await ref.read(recordingServiceProvider).startRecording(path);
      state = AsyncData(RecordingState(
        status: RecordingStatus.recording,
        path: path,
      ));
    } on RecordingPermissionDeniedException catch (error) {
      state = AsyncData(RecordingState(
        status: RecordingStatus.error,
        error: error.toString(),
      ));
    } catch (error) {
      state = AsyncData(RecordingState(
        status: RecordingStatus.error,
        error: error.toString(),
      ));
    }
  }

  Future<void> stop() async {
    final path = await ref.read(recordingServiceProvider).stopRecording();
    state = AsyncData(RecordingState(
      status: RecordingStatus.stopped,
      path: path,
    ));
  }

  Future<void> cancel() async {
    await ref.read(recordingServiceProvider).cancelRecording();
    state = const AsyncData(RecordingState(status: RecordingStatus.idle));
  }
}
