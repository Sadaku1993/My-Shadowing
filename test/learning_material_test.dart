import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/library/domain/material.dart';

void main() {
  test('new JSON separates source audio, full text, and segments', () {
    final material = LearningMaterial(
      id: 'material-1',
      title: 'Reference',
      sourceAudioPath:
          '/Documents/My-Shadowing/materials/material-1/source_audio.mp3',
      fullTextPath:
          '/Documents/My-Shadowing/materials/material-1/full_text.txt',
      text: 'Full text',
      segments: const [
        ReferenceSegment(
          id: 'segment-1',
          materialId: 'material-1',
          audioPath:
              '/Documents/My-Shadowing/materials/material-1/segments/segment_001.mp3',
          textPath:
              '/Documents/My-Shadowing/materials/material-1/segments/segment_001.txt',
          startSec: 0,
          endSec: 30,
          reason: 'Sentence end',
          text: 'Segment text',
        ),
      ],
      createdAt: DateTime(2026),
    );

    final decoded = LearningMaterial.fromJson(material.toJson());

    expect(decoded.sourceAudioPath, material.sourceAudioPath);
    expect(decoded.fullTextPath, material.fullTextPath);
    expect(decoded.text, 'Full text');
    expect(decoded.segments.single.audioPath, material.segments.single.audioPath);
    expect(decoded.segments.single.textPath, material.segments.single.textPath);
    expect(decoded.segments.single.text, 'Segment text');
  });

  test('old filePath JSON migrates to sourceAudioPath', () {
    final material = LearningMaterial.fromJson({
      'id': 'material-1',
      'title': 'Reference',
      'filePath': '/old/reference.mp3',
      'createdAt': '2026-01-01T00:00:00.000',
    });

    expect(material.sourceAudioPath, '/old/reference.mp3');
    expect(material.filePath, '/old/reference.mp3');
  });
}
