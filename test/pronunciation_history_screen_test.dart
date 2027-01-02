import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/pronunciation_result_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/pronunciation_result.dart';
import 'package:my_shadowing_app/features/practice/presentation/pronunciation_history_screen.dart';

void main() {
  testWidgets('history screen displays saved pronunciation result',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pronunciationResultRepositoryProvider.overrideWithValue(
            const _FakeResultRepository(),
          ),
        ],
        child: const MaterialApp(home: PronunciationHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('総合スコア: 82'), findsOneWidget);
    expect(find.textContaining('教材ID: material-1'), findsOneWidget);
  });
}

class _FakeResultRepository implements PronunciationResultRepository {
  const _FakeResultRepository();

  @override
  Future<List<PronunciationResult>> loadAll() async => [
        PronunciationResult(
          id: 'result-1',
          recordingId: 'recording-1',
          materialId: 'material-1',
          submittedAt: DateTime(2026),
          overallScore: 82,
          pronunciationScore: 80,
          fluencyScore: 85,
          intonationScore: 81,
          feedback: 'Good overall.',
          script: 'This is a script.',
          goodPoints: const [],
          developmentPoints: const [],
        ),
      ];

  @override
  Future<void> saveAll(List<PronunciationResult> results) async {}
}
