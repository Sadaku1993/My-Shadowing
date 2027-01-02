import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/recording.dart';

class RecordingSaveService {
  RecordingSaveService({
    Future<Directory> Function()? documentsDirectoryProvider,
  }) : _documentsDirectoryProvider =
            documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _documentsDirectoryProvider;

  Future<Recording> save({
    required String sourcePath,
    required String materialId,
  }) async {
    final documents = await _documentsDirectoryProvider();
    final recordingId =
        'recording_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
    final recordingDirectory = Directory(
      '${documents.path}/My-Shadowing/materials/$materialId/recordings',
    );
    await recordingDirectory.create(recursive: true);
    final destination =
        File('${recordingDirectory.path}/$recordingId.m4a');
    await File(sourcePath).copy(destination.path);
    return Recording(
      id: recordingId,
      materialId: materialId,
      filePath: destination.path,
      durationMs: 0,
      createdAt: DateTime.now(),
    );
  }

  Future<void> delete(Recording recording) async {
    final file = File(recording.filePath);
    if (file.existsSync()) {
      await file.delete();
    }
  }
}
