import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/recording_save_service.dart';

void main() {
  test('save copies recording into material recordings folder', () async {
    final temp = await Directory.systemTemp.createTemp('recording-save-test');
    final source = File('${temp.path}/source.m4a');
    await source.writeAsBytes([1, 2, 3]);
    final service = RecordingSaveService(
      documentsDirectoryProvider: () async => temp,
    );

    final recording = await service.save(
      sourcePath: source.path,
      materialId: 'material-1',
    );

    expect(recording.materialId, 'material-1');
    expect(File(recording.filePath).existsSync(), isTrue);
    expect(await File(recording.filePath).readAsBytes(), [1, 2, 3]);
    await temp.delete(recursive: true);
  });
}
