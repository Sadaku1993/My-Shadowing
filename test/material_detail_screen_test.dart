import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/library/domain/material.dart';
import 'package:my_shadowing_app/features/library/presentation/material_detail_screen.dart';
import 'package:my_shadowing_app/features/practice/data/practice_record_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/practice_record.dart';

void main() {
  testWidgets('material detail displays text and practice action',
      (tester) async {
    final material = LearningMaterial(
      id: 'material-1',
      title: 'Reference',
      sourceAudioPath: '/Documents/source.mp3',
      text: 'This is full text.',
      createdAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceRecordRepositoryProvider.overrideWithValue(
            const _EmptyPracticeRecordRepository(),
          ),
        ],
        child: MaterialApp(
          home: MaterialDetailScreen(material: material),
        ),
      ),
    );

    expect(find.text('Reference'), findsWidgets);
    expect(find.text('This is full text.'), findsOneWidget);
    expect(find.text('教材全体を練習'), findsOneWidget);
    expect(find.textContaining('課題1'), findsOneWidget);
  });
}

class _EmptyPracticeRecordRepository implements PracticeRecordRepository {
  const _EmptyPracticeRecordRepository();

  @override
  Future<List<PracticeRecord>> loadAll() async => const [];

  @override
  Future<void> saveAll(List<PracticeRecord> records) async {}
}
