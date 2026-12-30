import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/library/presentation/add_material_screen.dart';

void main() {
  testWidgets('SC-007 initial state explains audio-only upload', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: AddMaterialScreen()),
      ),
    );

    expect(find.text('学習教材を追加'), findsOneWidget);
    expect(find.text('音声データのみをアップロードしてください。'), findsOneWidget);
    expect(find.text('対応形式: WAV / MP3 / M4A'), findsOneWidget);
    expect(find.text('音声を選択'), findsOneWidget);
    expect(find.text('英文テキストを作成'), findsOneWidget);
  });
}
