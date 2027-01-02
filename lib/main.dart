import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/library/data/material_repository.dart';
import 'features/practice/data/recording_repository.dart';
import 'features/practice/data/pronunciation_result_repository.dart';
import 'features/practice/data/practice_record_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        materialRepositoryProvider.overrideWithValue(
          SharedPreferencesMaterialRepository(preferences),
        ),
        recordingRepositoryProvider.overrideWithValue(
          SharedPreferencesRecordingRepository(preferences),
        ),
        pronunciationResultRepositoryProvider.overrideWithValue(
          SharedPreferencesPronunciationResultRepository(preferences),
        ),
        practiceRecordRepositoryProvider.overrideWithValue(
          SharedPreferencesPracticeRecordRepository(preferences),
        ),
      ],
      child: const MyShadowingApp(),
    ),
  );
}
