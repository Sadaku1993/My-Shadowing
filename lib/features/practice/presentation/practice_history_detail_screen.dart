import 'package:flutter/material.dart';

import '../domain/practice_record.dart';

class PracticeHistoryDetailScreen extends StatelessWidget {
  const PracticeHistoryDetailScreen({
    super.key,
    required this.materialId,
    required this.records,
  });

  static const routeName = '/practice-history-detail';

  final String materialId;
  final List<PracticeRecord> records;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('教材 $materialId の練習履歴')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final record = records[index];
          return Card(
            child: ListTile(
              title: Text(record.practicedAt.toLocal().toString()),
              subtitle: Text(
                '練習時間: ${(record.durationMs / 1000).toStringAsFixed(1)}秒\n'
                '課題: ${record.courseIndex}',
              ),
            ),
          );
        },
      ),
    );
  }
}
