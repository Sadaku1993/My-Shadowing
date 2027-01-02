import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/recording_save_service.dart';
import '../domain/recording.dart';
import 'recordings_provider.dart';
import 'playback_provider.dart';

final recordingSaveServiceProvider = Provider<RecordingSaveService>(
  (ref) => RecordingSaveService(),
);

class RecordingListScreen extends ConsumerWidget {
  const RecordingListScreen({super.key});

  static const routeName = '/recordings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordings = ref.watch(recordingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('録音一覧')),
      body: recordings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (items) => items.isEmpty
            ? const Center(child: Text('録音がありません'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, index) => _RecordingTile(
                  recording: items[index],
                  onPlay: () async {
                    await ref.read(playbackProvider.notifier).load(
                          items[index].filePath,
                        );
                    await ref.read(playbackProvider.notifier).play();
                  },
                  onDelete: () async {
                    await ref
                        .read(recordingSaveServiceProvider)
                        .delete(items[index]);
                    await ref
                        .read(recordingsProvider.notifier)
                        .remove(items[index].id);
                  },
                ),
              ),
      ),
    );
  }
}

class _RecordingTile extends StatelessWidget {
  const _RecordingTile({
    required this.recording,
    required this.onDelete,
    required this.onPlay,
  });

  final Recording recording;
  final VoidCallback onDelete;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(recording.createdAt.toLocal().toString()),
        subtitle: Text(
          '教材ID: ${recording.materialId}\n'
          '保存先: ${recording.filePath}',
        ),
        leading: Semantics(
          button: true,
          label: '録音を再生',
          child: IconButton(
          tooltip: '録音を再生',
          onPressed: onPlay,
            icon: const Icon(Icons.play_arrow),
          ),
        ),
        trailing: IconButton(
          tooltip: '録音を削除',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}
