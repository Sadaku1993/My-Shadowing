import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/library/data/material_save_service.dart';
import 'package:my_shadowing_app/features/library/data/reference_process_api_service.dart';

void main() {
  test('partial save failure removes material folder', () async {
    final temp = await Directory.systemTemp.createTemp('material-save-test');
    final source = File('${temp.path}/source.mp3');
    await source.writeAsBytes([1, 2, 3]);
    final service = MaterialSaveService(
      documentsDirectoryProvider: () async => temp,
      materialIdGenerator: () => 'material-test',
      metadataWriter: (_, __) => throw const FileSystemException('metadata fail'),
    );
    const response = ReferenceProcessResponseDto(
      processId: 'process-test',
      sourceFilename: 'source.mp3',
      expiresAt: '2026-12-30T12:00:00Z',
      segments: const [
        ReferenceProcessSegmentDto(
          segmentIndex: 1,
          audioFilename: 'source_001.mp3',
          textFilename: 'source_001.txt',
          audioDownloadUrl: '/segment/1',
          start: 0,
          end: 30,
          reason: 'Sentence end',
          text: 'Segment text',
        ),
      ],
    );

    await expectLater(
      service.saveReferenceProcess(
        sourceAudioPath: source.path,
        title: 'Source',
        response: response,
        segmentAudio: {
          1: Uint8List.fromList([4, 5, 6]),
        },
      ),
      throwsA(isA<FileSystemException>()),
    );

    expect(
      Directory('${temp.path}/My-Shadowing/materials/material-test').existsSync(),
      isFalse,
    );
    await temp.delete(recursive: true);
  });
}
