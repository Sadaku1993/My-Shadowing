import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pronunciation_result_repository.dart';
import '../domain/pronunciation_result.dart';

final pronunciationResultsProvider =
    AsyncNotifierProvider<PronunciationResultsNotifier,
        List<PronunciationResult>>(
  PronunciationResultsNotifier.new,
);

class PronunciationResultsNotifier
    extends AsyncNotifier<List<PronunciationResult>> {
  @override
  Future<List<PronunciationResult>> build() async {
    return ref.read(pronunciationResultRepositoryProvider).loadAll();
  }

  Future<void> add(PronunciationResult result) async {
    final repository = ref.read(pronunciationResultRepositoryProvider);
    final current = state.value ?? const [];
    final updated = [...current, result];
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }

  Future<void> removeMaterial(String materialId) async {
    final repository = ref.read(pronunciationResultRepositoryProvider);
    final current = state.value ?? const [];
    final updated =
        current.where((item) => item.materialId != materialId).toList();
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }
}
