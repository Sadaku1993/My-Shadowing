import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/practice_record_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/practice_record.dart';
import 'package:my_shadowing_app/features/practice/presentation/practice_history_screen.dart';

void main() {
  testWidgets('practice history groups material totals', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceRecordRepositoryProvider.overrideWithValue(
            const _FakePracticeRecordRepository(),
          ),
        ],
        child: const MaterialApp(home: PracticeHistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('教材ID: material-1'), findsOneWidget);
    expect(find.textContaining('練習回数: 2'), findsOneWidget);
    expect(find.textContaining('合計時間: 1.0分'), findsOneWidget);
  });
}

class _FakePracticeRecordRepository implements PracticeRecordRepository {
  const _FakePracticeRecordRepository();

  @override
  Future<List<PracticeRecord>> loadAll() async => [
        PracticeRecord(
          id: 'practice-1',
          materialId: 'material-1',
          practicedAt: DateTime(2026),
          durationMs: 30000,
          repeatCount: 0,
        ),
        PracticeRecord(
          id: 'practice-2',
          materialId: 'material-1',
          practicedAt: DateTime(2026, 1, 2),
          durationMs: 30000,
          repeatCount: 0,
        ),
      ];

  @override
  Future<void> saveAll(List<PracticeRecord> records) async {}
}
