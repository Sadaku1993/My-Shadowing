import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/material.dart';
import 'add_material_screen.dart';
import 'library_provider.dart';
import '../../practice/presentation/pronunciation_history_screen.dart';
import '../../practice/presentation/practice_history_screen.dart';
import '../../practice/presentation/recordings_provider.dart';
import '../../practice/presentation/pronunciation_results_provider.dart';
import 'material_detail_screen.dart';
import 'add_material_provider.dart';
import '../../settings/presentation/gemini_settings_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  static const routeName = '/';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materials = ref.watch(libraryMaterialsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('教材一覧'),
        actions: [
          IconButton(
            tooltip: '練習履歴',
            onPressed: () => Navigator.of(context).pushNamed(
              PracticeHistoryScreen.routeName,
            ),
            icon: const Icon(Icons.timeline),
          ),
          IconButton(
            tooltip: '添削結果一覧',
            onPressed: () => Navigator.of(context).pushNamed(
              PronunciationHistoryScreen.routeName,
            ),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: '学習教材を追加',
        onPressed: () =>
            Navigator.of(context).pushNamed(AddMaterialScreen.routeName),
        child: const Icon(Icons.add),
      ),
      body: materials.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(message: error.toString()),
        data: (items) => items.isEmpty
            ? const _EmptyView()
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, index) => _MaterialCard(
                  material: items[index],
                  onTap: () => Navigator.of(context).pushNamed(
                    MaterialDetailScreen.routeName,
                    arguments: items[index],
                  ),
                  onDelete: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('教材を削除しますか？'),
                      content: const Text(
                        '教材フォルダ・録音一覧・添削結果一覧から教材を削除します。',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('キャンセル'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('削除'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) {
                    return;
                  }
                  try {
                    await ref
                        .read(libraryMaterialsProvider.notifier)
                        .remove(items[index].id);
                    await ref.read(materialSaveServiceProvider).deleteMaterial(
                          items[index],
                        );
                  } catch (_) {
                    await ref
                        .read(libraryMaterialsProvider.notifier)
                        .add(items[index]);
                    if (!context.mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          '教材を削除できませんでした。教材一覧を復元しました。',
                        ),
                      ),
                    );
                    return;
                  }
                  await ref
                      .read(recordingsProvider.notifier)
                      .removeMaterial(items[index].id);
                  await ref
                      .read(pronunciationResultsProvider.notifier)
                      .removeMaterial(items[index].id);
                },
                ),
              ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            Navigator.of(context).pushNamed(
              GeminiSettingsScreen.routeName,
            );
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books),
            label: '教材一覧',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'マイページ',
          ),
        ],
      ),
    );
  }
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({
    required this.material,
    required this.onTap,
    required this.onDelete,
  });

  final LearningMaterial material;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Semantics(
          button: true,
          label: '教材 ${material.title}',
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  material.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: '教材を削除',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  material.text?.isNotEmpty == true
                      ? material.text!
                      : '英文テキストは未作成です',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          '教材がありません。\n＋ボタンから音声を選択してください。',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          '教材一覧を読み込めませんでした。\n$message',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
