import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/library/domain/material.dart';
import 'package:my_shadowing_app/features/practice/data/recording_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/recording.dart';
import 'package:my_shadowing_app/features/practice/presentation/practice_recording_screen.dart';

void main() {
  testWidgets('practice screen offers source and latest recording',
      (tester) async {
    final material = LearningMaterial(
      id: 'material-1',
      title: 'Reference',
      sourceAudioPath: '/Documents/source.mp3',
      text: 'Full text',
      createdAt: DateTime(2026),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recordingRepositoryProvider.overrideWithValue(
            const _FakeRecordingRepository(),
          ),
        ],
        child: MaterialApp(
          home: PracticeRecordingScreen(
            sourceAudioPath: material.sourceAudioPath,
            material: material,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('教材音声'), findsOneWidget);
    expect(find.text('最新録音'), findsOneWidget);
  });
}

class _FakeRecordingRepository implements RecordingRepository {
  const _FakeRecordingRepository();

  @override
  Future<List<Recording>> loadAll() async => [
        Recording(
          id: 'recording-1',
          materialId: 'material-1',
          filePath: '/Documents/recording-1.m4a',
          durationMs: 3000,
          createdAt: DateTime(2026),
        ),
      ];

  @override
  Future<void> saveAll(List<Recording> recordings) async {}
}
