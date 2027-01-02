import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/recording_repository.dart';
import '../domain/recording.dart';

final recordingsProvider =
    AsyncNotifierProvider<RecordingsNotifier, List<Recording>>(
  RecordingsNotifier.new,
);

class RecordingsNotifier extends AsyncNotifier<List<Recording>> {
  @override
  Future<List<Recording>> build() async {
    return ref.read(recordingRepositoryProvider).loadAll();
  }

  Future<void> add(Recording recording) async {
    final repository = ref.read(recordingRepositoryProvider);
    final current = state.value ?? const [];
    final updated = [...current, recording];
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }

  Future<void> remove(String id) async {
    final repository = ref.read(recordingRepositoryProvider);
    final current = state.value ?? const [];
    final updated = current.where((item) => item.id != id).toList();
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }

  Future<void> removeMaterial(String materialId) async {
    final repository = ref.read(recordingRepositoryProvider);
    final current = state.value ?? const [];
    final updated =
        current.where((item) => item.materialId != materialId).toList();
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }
}
