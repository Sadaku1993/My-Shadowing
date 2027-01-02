import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/practice/data/recording_repository.dart';
import 'package:my_shadowing_app/features/practice/domain/recording.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('recording repository persists material-linked recording', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = SharedPreferencesRecordingRepository(preferences);
    final recording = Recording(
      id: 'recording-1',
      materialId: 'material-1',
      filePath: '/Documents/recording-1.m4a',
      durationMs: 3000,
      createdAt: DateTime(2026),
    );

    await repository.saveAll([recording]);
    final loaded = await repository.loadAll();

    expect(loaded.single.id, 'recording-1');
    expect(loaded.single.materialId, 'material-1');
    expect(loaded.single.filePath, '/Documents/recording-1.m4a');
  });
}
