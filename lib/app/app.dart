import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/library/presentation/add_material_screen.dart';
import '../features/library/domain/material.dart';
import '../features/practice/presentation/practice_recording_screen.dart';
import '../features/practice/presentation/pronunciation_result_screen.dart';
import '../features/practice/data/pronunciation_api_service.dart';
import '../features/practice/presentation/recording_list_screen.dart';
import '../features/practice/presentation/pronunciation_history_screen.dart';
import '../features/practice/presentation/practice_history_screen.dart';
import '../features/practice/presentation/practice_history_detail_screen.dart';
import '../features/practice/domain/practice_record.dart';
import '../features/library/presentation/material_detail_screen.dart';
import '../features/settings/presentation/gemini_settings_screen.dart';

class MyShadowingApp extends StatelessWidget {
  const MyShadowingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My-Shadowing',
      theme: AppTheme.light,
      initialRoute: LibraryScreen.routeName,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case LibraryScreen.routeName:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LibraryScreen(),
      );
    case AddMaterialScreen.routeName:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AddMaterialScreen(),
      );
    case GeminiSettingsScreen.routeName:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GeminiSettingsScreen(),
      );
    case MaterialDetailScreen.routeName:
      final material = settings.arguments;
      if (material is! LearningMaterial) {
        return null;
      }
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => MaterialDetailScreen(material: material),
      );
    case PracticeRecordingScreen.routeName:
      final arguments = settings.arguments;
      final sourceAudioPath = arguments is String
          ? arguments
          : arguments is LearningMaterial
              ? arguments.sourceAudioPath
              : arguments is Map<String, Object?>
                  ? (arguments['material'] as LearningMaterial?)
                      ?.sourceAudioPath
              : null;
      final material =
          arguments is LearningMaterial
              ? arguments
              : arguments is Map<String, Object?>
                  ? arguments['material'] as LearningMaterial?
                  : null;
      final courseIndex = arguments is Map<String, Object?>
          ? arguments['courseIndex'] as int? ?? 1
          : 1;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            PracticeRecordingScreen(
              sourceAudioPath: sourceAudioPath,
              material: material,
              courseIndex: courseIndex,
            ),
      );
    case PronunciationResultScreen.routeName:
      final result = settings.arguments;
      if (result is! PronunciationResponseDto) {
        return null;
      }
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => PronunciationResultScreen(result: result),
      );
    case RecordingListScreen.routeName:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RecordingListScreen(),
      );
    case PronunciationHistoryScreen.routeName:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PronunciationHistoryScreen(),
      );
    case PracticeHistoryScreen.routeName:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PracticeHistoryScreen(),
      );
    case PracticeHistoryDetailScreen.routeName:
      final arguments = settings.arguments;
      if (arguments is! Map<String, Object?> ||
          arguments['materialId'] is! String ||
          arguments['records'] is! List<PracticeRecord>) {
        return null;
      }
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => PracticeHistoryDetailScreen(
          materialId: arguments['materialId'] as String,
          records: arguments['records'] as List<PracticeRecord>,
        ),
      );
    default:
      return null;
  }
}
