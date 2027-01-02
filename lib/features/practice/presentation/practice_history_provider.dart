import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/practice_record_repository.dart';
import '../domain/practice_record.dart';
import '../../library/presentation/library_provider.dart';

final practiceHistoryProvider =
    AsyncNotifierProvider<PracticeHistoryNotifier, List<PracticeRecord>>(
  PracticeHistoryNotifier.new,
);

class PracticeHistoryNotifier extends AsyncNotifier<List<PracticeRecord>> {
  @override
  Future<List<PracticeRecord>> build() async {
    return ref.read(practiceRecordRepositoryProvider).loadAll();
  }

  Future<void> add(PracticeRecord record) async {
    final repository = ref.read(practiceRecordRepositoryProvider);
    final current = state.value ?? const [];
    final updated = [...current, record];
    await repository.saveAll(updated);
    state = AsyncData(updated);
    await ref.read(libraryMaterialsProvider.notifier).markPracticed(
          record.materialId,
          record.practicedAt,
        );
  }
}
