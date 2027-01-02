import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/practice_record.dart';
import 'practice_history_provider.dart';
import 'practice_history_detail_screen.dart';

class PracticeHistoryScreen extends ConsumerWidget {
  const PracticeHistoryScreen({super.key});

  static const routeName = '/practice-history';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(practiceHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('練習履歴')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (records) {
          if (records.isEmpty) {
            return const Center(child: Text('練習履歴がありません'));
          }
          final grouped = <String, List<PracticeRecord>>{};
          for (final record in records) {
            grouped.putIfAbsent(record.materialId, () => []).add(record);
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: grouped.entries.map((entry) {
              final totalMs =
                  entry.value.fold<int>(0, (sum, record) => sum + record.durationMs);
              final last = entry.value
                  .map((record) => record.practicedAt)
                  .reduce((a, b) => a.isAfter(b) ? a : b);
              return Card(
                child: ListTile(
                  onTap: () => Navigator.of(context).pushNamed(
                    PracticeHistoryDetailScreen.routeName,
                    arguments: {
                      'materialId': entry.key,
                      'records': entry.value,
                    },
                  ),
                  title: Text('教材ID: ${entry.key}'),
                  subtitle: Text(
                    '練習回数: ${entry.value.length}\n'
                    '合計時間: ${(totalMs / 60000).toStringAsFixed(1)}分\n'
                    '最終練習: ${last.toLocal()}',
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
