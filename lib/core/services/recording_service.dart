import 'package:record/record.dart';

abstract interface class RecordingPort {
  Future<bool> hasPermission();
  Future<void> start(String path);
  Future<String?> stop();
  Future<void> cancel();
  Future<void> dispose();
}

class RecordRecordingPort implements RecordingPort {
  RecordRecordingPort({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String path) {
    return _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1),
      path: path,
    );
  }

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();
}

class RecordingPermissionDeniedException implements Exception {
  const RecordingPermissionDeniedException();

  @override
  String toString() {
    return 'マイク権限が必要です。設定画面でマイクへのアクセスを許可してください。';
  }
}

class RecordingService {
  RecordingService({RecordingPort? port})
      : _port = port ?? RecordRecordingPort();

  final RecordingPort _port;

  Future<void> startRecording(String path) async {
    if (!await _port.hasPermission()) {
      throw const RecordingPermissionDeniedException();
    }
    await _port.start(path);
  }

  Future<String?> stopRecording() => _port.stop();

  Future<void> cancelRecording() => _port.cancel();

  Future<void> dispose() => _port.dispose();
}
