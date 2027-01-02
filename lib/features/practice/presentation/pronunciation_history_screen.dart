import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pronunciation_api_service.dart';
import '../domain/pronunciation_result.dart';
import 'pronunciation_result_screen.dart';
import 'pronunciation_results_provider.dart';

class PronunciationHistoryScreen extends ConsumerWidget {
  const PronunciationHistoryScreen({super.key});

  static const routeName = '/pronunciation-history';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(pronunciationResultsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('添削結果一覧')),
      body: results.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (items) => items.isEmpty
            ? const Center(child: Text('添削結果がありません'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, index) => _ResultTile(
                  result: items[index],
                  onTap: () {
                    final result = items[index];
                    Navigator.of(context).pushNamed(
                      PronunciationResultScreen.routeName,
                      arguments: PronunciationResponseDto(
                        overallScore: result.overallScore,
                        pronunciationScore: result.pronunciationScore,
                        fluencyScore: result.fluencyScore,
                        intonationScore: result.intonationScore,
                        feedback: result.feedback,
                        script: result.script,
                        goodPoints: result.goodPoints
                            .map(
                              (point) => FeedbackPointDto(
                                phrase: point.phrase,
                                category: point.category,
                                feedback: point.feedback,
                                advice: point.advice,
                              ),
                            )
                            .toList(growable: false),
                        developmentPoints: result.developmentPoints
                            .map(
                              (point) => FeedbackPointDto(
                                phrase: point.phrase,
                                category: point.category,
                                feedback: point.feedback,
                                advice: point.advice,
                              ),
                            )
                            .toList(growable: false),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result, required this.onTap});

  final PronunciationResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text('総合スコア: ${result.overallScore ?? "-"}'),
        subtitle: Text(
          '${result.submittedAt.toLocal()}\n'
          '教材ID: ${result.materialId}\n'
          '${result.feedback}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
