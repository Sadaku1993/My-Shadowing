import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/pronunciation_api_service.dart';
import 'package:my_shadowing_app/features/practice/presentation/pronunciation_result_screen.dart';

void main() {
  testWidgets('pronunciation result displays scores and feedback',
      (tester) async {
    const result = PronunciationResponseDto(
      overallScore: 82,
      pronunciationScore: 80,
      fluencyScore: 85,
      intonationScore: 81,
      feedback: '全体的に良く聞こえます。',
      script: 'This is a script.',
      goodPoints: [
        FeedbackPointDto(
          phrase: 'good phrase',
          category: '連結',
          feedback: '自然に発音できています。',
        ),
      ],
      developmentPoints: [
        FeedbackPointDto(
          phrase: 'development phrase',
          category: '弱系',
          feedback: '弱形を意識してください。',
          advice: '弱く発音する練習をしてください。',
        ),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: PronunciationResultScreen(result: result),
      ),
    );

    expect(find.text('総合スコア: 82'), findsOneWidget);
    expect(find.text('発音: 80'), findsOneWidget);
    expect(find.text('流暢さ: 85'), findsOneWidget);
    expect(find.text('イントネーション: 81'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Development'), findsOneWidget);
    expect(find.text('This is a script.'), findsOneWidget);
  });
}
