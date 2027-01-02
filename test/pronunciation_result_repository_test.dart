import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/pronunciation_result_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/pronunciation_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('pronunciation result repository persists result and feedback',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository =
        SharedPreferencesPronunciationResultRepository(preferences);
    final result = PronunciationResult(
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
      goodPoints: const [
        FeedbackPoint(
          phrase: 'good phrase',
          category: '連結',
          feedback: 'Natural.',
        ),
      ],
      developmentPoints: const [
        FeedbackPoint(
          phrase: 'development phrase',
          category: '弱系',
          feedback: 'Needs practice.',
          advice: 'Practice weak forms.',
        ),
      ],
    );

    await repository.saveAll([result]);
    final loaded = await repository.loadAll();

    expect(loaded.single.recordingId, 'recording-1');
    expect(loaded.single.materialId, 'material-1');
    expect(loaded.single.goodPoints.single.phrase, 'good phrase');
    expect(loaded.single.developmentPoints.single.advice,
        'Practice weak forms.');
  });
}
