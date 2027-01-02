import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/recording_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/recording.dart';
import 'package:my_shadowing_app/features/practice/presentation/practice_recording_screen.dart';

void main() {
  testWidgets('practice and recording tabs are available', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recordingRepositoryProvider.overrideWithValue(
            const _EmptyRecordingRepository(),
          ),
        ],
        child: MaterialApp(home: PracticeRecordingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('練習'), findsOneWidget);
    expect(find.text('録音'), findsOneWidget);
    expect(find.text('教材音声が指定されていません'), findsOneWidget);

    await tester.tap(find.text('録音'));
    await tester.pumpAndSettle();

    expect(find.text('録音待機'), findsOneWidget);
    expect(find.text('録音開始'), findsOneWidget);
    expect(find.text('録音停止'), findsOneWidget);
  });
}

class _EmptyRecordingRepository implements RecordingRepository {
  const _EmptyRecordingRepository();

  @override
  Future<List<Recording>> loadAll() async => const [];

  @override
  Future<void> saveAll(List<Recording> recordings) async {}
}
