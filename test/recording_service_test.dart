import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/core/services/recording_service.dart';

void main() {
  test('startRecording requests permission and starts recorder', () async {
    final port = _FakeRecordingPort(permissionGranted: true);
    final service = RecordingService(port: port);

    await service.startRecording('/tmp/recording.m4a');

    expect(port.permissionChecked, isTrue);
    expect(port.startedPath, '/tmp/recording.m4a');
  });

  test('startRecording throws clear permission error', () async {
    final port = _FakeRecordingPort(permissionGranted: false);
    final service = RecordingService(port: port);

    await expectLater(
      service.startRecording('/tmp/recording.m4a'),
      throwsA(isA<RecordingPermissionDeniedException>()),
    );
    expect(port.startCalled, isFalse);
  });

  test('stop, cancel and dispose delegate to recorder', () async {
    final port = _FakeRecordingPort(permissionGranted: true);
    final service = RecordingService(port: port);

    expect(await service.stopRecording(), '/tmp/stopped.m4a');
    await service.cancelRecording();
    await service.dispose();

    expect(port.stopCalled, isTrue);
    expect(port.cancelCalled, isTrue);
    expect(port.disposeCalled, isTrue);
  });
}

class _FakeRecordingPort implements RecordingPort {
  _FakeRecordingPort({required this.permissionGranted});

  final bool permissionGranted;
  bool permissionChecked = false;
  bool startCalled = false;
  bool stopCalled = false;
  bool cancelCalled = false;
  bool disposeCalled = false;
  String? startedPath;

  @override
  Future<bool> hasPermission() async {
    permissionChecked = true;
    return permissionGranted;
  }

  @override
  Future<void> start(String path) async {
    startCalled = true;
    startedPath = path;
  }

  @override
  Future<String?> stop() async {
    stopCalled = true;
    return '/tmp/stopped.m4a';
  }

  @override
  Future<void> cancel() async {
    cancelCalled = true;
  }

  @override
  Future<void> dispose() async {
    disposeCalled = true;
  }
}
