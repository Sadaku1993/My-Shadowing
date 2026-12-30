import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../domain/material.dart';
import 'reference_process_api_service.dart';

class MaterialSaveService {
  Future<LearningMaterial> saveReferenceProcess({
    required String sourceAudioPath,
    required String title,
    required ReferenceProcessResponseDto response,
    required Map<int, Uint8List> segmentAudio,
  }) async {
    final documents = await getApplicationDocumentsDirectory();
    final materialId =
        'material_${DateTime.now().millisecondsSinceEpoch}_${response.processId.substring(0, 8)}';
    final materialDirectory =
        Directory('${documents.path}/My-Shadowing/materials/$materialId');
    final segmentsDirectory = Directory('${materialDirectory.path}/segments');
    await segmentsDirectory.create(recursive: true);

    final sourceExtension = sourceAudioPath.split('.').last.toLowerCase();
    final sourceAudio = File(
      '${materialDirectory.path}/source_audio.$sourceExtension',
    );
    await File(sourceAudioPath).copy(sourceAudio.path);

    final fullText = response.segments.map((segment) => segment.text).join('\n\n');
    final fullTextFile = File('${materialDirectory.path}/full_text.txt');
    await fullTextFile.writeAsString(fullText, encoding: utf8);

    final segments = <ReferenceSegment>[];
    for (final segment in response.segments) {
      final extension = segment.audioFilename.split('.').last.toLowerCase();
      final audioFile = File(
        '${segmentsDirectory.path}/segment_${segment.segmentIndex.toString().padLeft(3, '0')}.$extension',
      );
      await audioFile.writeAsBytes(segmentAudio[segment.segmentIndex]!);
      final textFile = File(
        '${segmentsDirectory.path}/segment_${segment.segmentIndex.toString().padLeft(3, '0')}.txt',
      );
      await textFile.writeAsString(segment.text, encoding: utf8);
      segments.add(
        ReferenceSegment(
          id: '${materialId}_segment_${segment.segmentIndex}',
          materialId: materialId,
          audioPath: audioFile.path,
          textPath: textFile.path,
          startSec: segment.start,
          endSec: segment.end,
          reason: segment.reason,
          text: segment.text,
        ),
      );
    }

    final material = LearningMaterial(
      id: materialId,
      title: title,
      sourceAudioPath: sourceAudio.path,
      fullTextPath: fullTextFile.path,
      text: fullText,
      segments: segments,
      createdAt: DateTime.now(),
    );
    final metadataFile =
        File('${materialDirectory.path}/metadata.json');
    await metadataFile.writeAsString(
      jsonEncode(material.toJson()),
      encoding: utf8,
    );
    return material;
  }
}
