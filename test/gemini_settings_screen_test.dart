import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/settings/presentation/gemini_settings_screen.dart';

void main() {
  testWidgets('SC-008 initial UI shows Gemini settings fields',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: GeminiSettingsScreen()),
    );

    expect(find.text('Gemini接続設定'), findsOneWidget);
    expect(find.text('GEMINI_API_KEY'), findsOneWidget);
    expect(find.text('GEMINI_MODEL'), findsOneWidget);
    expect(find.text('MAX_AUDIO_SIZE_MB'), findsOneWidget);
    expect(find.text('接続テスト'), findsOneWidget);
    expect(find.byTooltip('APIキーを表示'), findsOneWidget);
  });

  testWidgets('SC-008 back button returns to original screen',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed(
                GeminiSettingsScreen.routeName,
              ),
              child: const Text('マイページ'),
            ),
          ),
        ),
        onGenerateRoute: (settings) {
          if (settings.name == GeminiSettingsScreen.routeName) {
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const GeminiSettingsScreen(),
            );
          }
          return null;
        },
      ),
    );

    await tester.tap(find.text('マイページ'));
    await tester.pumpAndSettle();
    expect(find.text('Gemini接続設定'), findsOneWidget);

    await tester.tap(find.byTooltip('元の画面へ戻る'));
    await tester.pumpAndSettle();
    expect(find.text('マイページ'), findsOneWidget);
  });
}
