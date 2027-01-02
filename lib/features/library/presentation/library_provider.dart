import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/material_repository.dart';
import '../domain/material.dart';

final libraryMaterialsProvider =
    AsyncNotifierProvider<LibraryMaterialsNotifier, List<LearningMaterial>>(
  LibraryMaterialsNotifier.new,
);

class LibraryMaterialsNotifier
    extends AsyncNotifier<List<LearningMaterial>> {
  @override
  Future<List<LearningMaterial>> build() async {
    final repository = ref.read(materialRepositoryProvider);
    return repository.loadAll();
  }

  Future<void> add(LearningMaterial material) async {
    final repository = ref.read(materialRepositoryProvider);
    final current = state.value ?? const [];
    final updated = [...current, material];
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }

  Future<void> remove(String id) async {
    final repository = ref.read(materialRepositoryProvider);
    final current = state.value ?? const [];
    final updated = current.where((item) => item.id != id).toList();
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }

  Future<void> markPracticed(String id, DateTime practicedAt) async {
    final repository = ref.read(materialRepositoryProvider);
    final current = state.value ?? const [];
    final updated = current.map((material) {
      if (material.id != id) {
        return material;
      }
      return material.copyWith(lastPracticedAt: practicedAt);
    }).toList(growable: false);
    await repository.saveAll(updated);
    state = AsyncData(updated);
  }
}
