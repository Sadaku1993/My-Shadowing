import 'package:flutter/material.dart';

import '../data/pronunciation_api_service.dart';

class PronunciationResultScreen extends StatelessWidget {
  const PronunciationResultScreen({
    super.key,
    required this.result,
  });

  static const routeName = '/pronunciation-result';

  final PronunciationResponseDto result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('添削結果'),
        leading: IconButton(
          tooltip: '戻る',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            '総合スコア: ${result.overallScore ?? "-"}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Text('発音: ${result.pronunciationScore ?? "-"}'),
          Text('流暢さ: ${result.fluencyScore ?? "-"}'),
          Text('イントネーション: ${result.intonationScore ?? "-"}'),
          const SizedBox(height: 24),
          Text(result.feedback),
          const SizedBox(height: 24),
          const Text(
            'Good',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...result.goodPoints.map(
            (point) => Card(
              child: ListTile(
                title: Text(point.phrase),
                subtitle: Text('${point.category}\n${point.feedback}'),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Development',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          ...result.developmentPoints.map(
            (point) => Card(
              child: ListTile(
                title: Text(point.phrase),
                subtitle: Text(
                  '${point.category}\n${point.feedback}\n'
                  '${point.advice ?? ""}',
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'スクリプト',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(result.script),
        ],
      ),
    );
  }
}
