import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/features/library/data/material_repository.dart';
import 'package:my_shadowing_app/features/library/domain/material.dart';
import 'package:my_shadowing_app/features/library/presentation/add_material_screen.dart';
import 'package:my_shadowing_app/features/library/presentation/library_screen.dart';

void main() {
  testWidgets('empty library explains how to add material', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          materialRepositoryProvider.overrideWithValue(
            const _EmptyMaterialRepository(),
          ),
        ],
        child: const MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('教材一覧'), findsOneWidget);
    expect(
      find.text('教材がありません。\n＋ボタンから音声を選択してください。'),
      findsOneWidget,
    );
  });

  testWidgets('add button navigates to SC-007', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          materialRepositoryProvider.overrideWithValue(
            const _EmptyMaterialRepository(),
          ),
        ],
        child: MaterialApp(
          onGenerateRoute: (settings) {
            if (settings.name == AddMaterialScreen.routeName) {
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => const AddMaterialScreen(),
              );
            }
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const LibraryScreen(),
            );
          },
          initialRoute: LibraryScreen.routeName,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('学習教材を追加'));
    await tester.pumpAndSettle();

    expect(find.text('学習教材を追加'), findsOneWidget);
    expect(find.text('音声を選択'), findsOneWidget);
  });
}

class _EmptyMaterialRepository implements MaterialRepository {
  const _EmptyMaterialRepository();

  @override
  Future<List<LearningMaterial>> loadAll() async => const [];

  @override
  Future<void> saveAll(List<LearningMaterial> materials) async {}
}
