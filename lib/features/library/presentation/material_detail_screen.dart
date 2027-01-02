import 'package:flutter/material.dart';

import '../domain/material.dart';
import '../../practice/presentation/practice_recording_screen.dart';
import '../../practice/presentation/practice_history_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MaterialDetailScreen extends ConsumerWidget {
  const MaterialDetailScreen({
    super.key,
    required this.material,
  });

  static const routeName = '/material-detail';

  final LearningMaterial material;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(practiceHistoryProvider);
    final records = history.value ?? const [];
    final courseCounts = List.generate(4, (index) {
      return records.where(
        (record) =>
            record.materialId == material.id &&
            record.courseIndex == index + 1,
      ).length;
    });
    return Scaffold(
      appBar: AppBar(
        title: Text(material.title),
        leading: IconButton(
          tooltip: '教材一覧へ戻る',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            material.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Text(
            material.text?.isNotEmpty == true
                ? material.text!
                : '英文テキストがありません',
          ),
          const SizedBox(height: 24),
          ...List.generate(4, (index) {
            final courseIndex = index + 1;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  PracticeRecordingScreen.routeName,
                  arguments: {
                    'material': material,
                    'courseIndex': courseIndex,
                  },
                ),
                child: Text(
                  '課題$courseIndex・練習回数${courseCounts[index]}',
                ),
              ),
            );
          }),
          Semantics(
            button: true,
            label: '教材全体を練習',
            child: FilledButton(
            onPressed: () => Navigator.of(context).pushNamed(
              PracticeRecordingScreen.routeName,
              arguments: {
                'material': material,
                'courseIndex': 1,
              },
            ),
              child: const Text('教材全体を練習'),
            ),
          ),
        ],
      ),
    );
  }
}
