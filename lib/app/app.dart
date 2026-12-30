import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/library/presentation/add_material_screen.dart';
import '../features/practice/presentation/practice_recording_screen.dart';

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
    case PracticeRecordingScreen.routeName:
      final sourceAudioPath = settings.arguments is String
          ? settings.arguments as String
          : null;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            PracticeRecordingScreen(sourceAudioPath: sourceAudioPath),
      );
    default:
      return null;
  }
}
