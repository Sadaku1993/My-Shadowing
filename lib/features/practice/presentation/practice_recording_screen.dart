import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'playback_provider.dart';
import 'recording_provider.dart';

class PracticeRecordingScreen extends ConsumerStatefulWidget {
  const PracticeRecordingScreen({
    super.key,
    this.sourceAudioPath,
  });

  static const routeName = '/practice-recording';

  final String? sourceAudioPath;

  @override
  ConsumerState<PracticeRecordingScreen> createState() =>
      _PracticeRecordingScreenState();
}

class _PracticeRecordingScreenState
    extends ConsumerState<PracticeRecordingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.sourceAudioPath != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(playbackProvider.notifier).load(widget.sourceAudioPath!);
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('練習・録音'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '練習'),
            Tab(text: '録音'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _PracticeTab(sourceAudioPath: widget.sourceAudioPath),
          const _RecordingTab(),
        ],
      ),
    );
  }
}

class _PracticeTab extends ConsumerWidget {
  const _PracticeTab({required this.sourceAudioPath});

  final String? sourceAudioPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playbackProvider);
    return playback.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text(error.toString())),
      data: (state) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            sourceAudioPath == null
                ? '教材音声が指定されていません'
                : '元音声: $sourceAudioPath',
          ),
          const SizedBox(height: 24),
          Text('再生位置: ${state.position.inSeconds}秒'),
          Text('長さ: ${state.duration.inSeconds}秒'),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: '再生',
                onPressed: state.status == PlaybackStatus.ready ||
                        state.status == PlaybackStatus.paused ||
                        state.status == PlaybackStatus.stopped
                    ? () => ref.read(playbackProvider.notifier).play()
                    : null,
                icon: const Icon(Icons.play_arrow),
              ),
              IconButton(
                tooltip: '一時停止',
                onPressed: state.status == PlaybackStatus.playing
                    ? () => ref.read(playbackProvider.notifier).pause()
                    : null,
                icon: const Icon(Icons.pause),
              ),
              IconButton(
                tooltip: '停止',
                onPressed: state.status == PlaybackStatus.playing ||
                        state.status == PlaybackStatus.paused
                    ? () => ref.read(playbackProvider.notifier).stop()
                    : null,
                icon: const Icon(Icons.stop),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [0.5, 1.0, 1.5, 2.0]
                .map(
                  (speed) => ChoiceChip(
                    label: Text('${speed}x'),
                    selected: state.speed == speed,
                    onSelected: (_) =>
                        ref.read(playbackProvider.notifier).setSpeed(speed),
                  ),
                )
                .toList(),
          ),
          if (state.error != null)
            Text(state.error!, style: const TextStyle(color: Colors.red)),
        ],
      ),
    );
  }
}

class _RecordingTab extends ConsumerWidget {
  const _RecordingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recording = ref.watch(recordingProvider);
    return recording.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text(error.toString())),
      data: (state) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            state.status == RecordingStatus.recording
                ? '録音中'
                : state.status == RecordingStatus.stopped
                    ? '録音完了'
                    : '録音待機',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: state.status == RecordingStatus.recording
                ? null
                : () async {
                    final directory =
                        await getApplicationDocumentsDirectory();
                    final path =
                        '${directory.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';
                    await ref.read(recordingProvider.notifier).start(path);
                  },
            child: const Text('録音開始'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: state.status == RecordingStatus.recording
                ? () => ref.read(recordingProvider.notifier).stop()
                : null,
            child: const Text('録音停止'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: state.status == RecordingStatus.recording
                ? () => ref.read(recordingProvider.notifier).cancel()
                : null,
            child: const Text('録音キャンセル'),
          ),
          if (state.path != null) ...[
            const SizedBox(height: 16),
            Text('保存先: ${state.path}'),
          ],
          if (state.error != null) ...[
            const SizedBox(height: 16),
            Text(
              state.error!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
        ],
      ),
    );
  }
}
