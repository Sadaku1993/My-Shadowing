import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../library/domain/material.dart';
import 'playback_provider.dart';
import 'recording_provider.dart';
import 'pronunciation_provider.dart';
import 'pronunciation_result_screen.dart';
import 'recording_list_screen.dart';
import 'recordings_provider.dart';
import 'pronunciation_results_provider.dart';
import '../data/recording_save_service.dart';
import '../domain/pronunciation_result.dart';
import '../domain/practice_record.dart';
import '../domain/recording.dart';
import 'practice_history_provider.dart';
import 'comparison_provider.dart';

class PracticeRecordingScreen extends ConsumerStatefulWidget {
  const PracticeRecordingScreen({
    super.key,
    this.sourceAudioPath,
    this.material,
    this.courseIndex = 1,
  });

  static const routeName = '/practice-recording';

  final String? sourceAudioPath;
  final LearningMaterial? material;
  final int courseIndex;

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
          _PracticeTab(
            sourceAudioPath: widget.sourceAudioPath,
            material: widget.material,
            courseIndex: widget.courseIndex,
          ),
          _RecordingTab(material: widget.material),
        ],
      ),
    );
  }
}

class _PracticeTab extends ConsumerStatefulWidget {
  const _PracticeTab({
    required this.sourceAudioPath,
    required this.material,
    required this.courseIndex,
  });

  final String? sourceAudioPath;
  final LearningMaterial? material;
  final int courseIndex;

  @override
  ConsumerState<_PracticeTab> createState() => _PracticeTabState();
}

class _PracticeTabState extends ConsumerState<_PracticeTab> {
  bool _subtitleVisible = true;
  Duration _loopStart = Duration.zero;
  Duration _loopEnd = const Duration(seconds: 5);
  late final DateTime _sessionStartedAt;
  String _selectedAudio = 'source';

  @override
  void initState() {
    super.initState();
    _sessionStartedAt = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(playbackProvider);
    final recordings = ref.watch(recordingsProvider);
    final recordingItems =
        recordings.hasValue ? recordings.value : const [];
    final latestRecording = recordingItems
            ?.where(
              (recording) =>
                  recording.materialId == widget.material?.id,
            )
            .fold<Recording?>(
              null,
              (latest, recording) =>
                  latest == null ||
                          recording.createdAt.isAfter(latest.createdAt)
                      ? recording
                      : latest,
            );
    return playback.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text(error.toString())),
      data: (state) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            widget.sourceAudioPath == null
                ? '教材音声が指定されていません'
                : '元音声: ${widget.sourceAudioPath}',
          ),
          if (latestRecording != null)
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('教材音声'),
                  selected: _selectedAudio == 'source',
                  onSelected: (_) {
                    setState(() => _selectedAudio = 'source');
                    ref.read(playbackProvider.notifier).load(
                          widget.sourceAudioPath!,
                        );
                  },
                ),
          if (latestRecording != null)
            OutlinedButton(
              onPressed: () =>
                  ref.read(comparisonProvider.notifier).stopBoth(),
              child: const Text('同時再生を停止'),
            ),
          if (latestRecording != null)
                Semantics(
                  button: true,
                  label: '教材音声と最新録音を同時再生',
                  child: FilledButton(
                  onPressed: () async {
                    await ref.read(comparisonProvider.notifier).load(
                          widget.sourceAudioPath!,
                          latestRecording.filePath,
                        );
                    await ref.read(comparisonProvider.notifier).playBoth();
                  },
                    child: const Text('教材音声と録音を同時再生'),
                  ),
                ),
                ChoiceChip(
                  label: const Text('最新録音'),
                  selected: _selectedAudio == 'recording',
                  onSelected: (_) {
                    setState(() => _selectedAudio = 'recording');
                    ref.read(playbackProvider.notifier).load(
                          latestRecording.filePath,
                        );
                  },
                ),
              ],
            ),
          const SizedBox(height: 24),
          Text('再生位置: ${state.position.inSeconds}秒'),
          Text('長さ: ${state.duration.inSeconds}秒'),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: '練習終了・履歴を保存',
            child: FilledButton(
            onPressed: widget.material == null
                ? null
                : () async {
                    final now = DateTime.now();
                    final durationMs =
                        now.difference(_sessionStartedAt).inMilliseconds;
                    await ref.read(practiceHistoryProvider.notifier).add(
                          PracticeRecord(
                            id:
                                'practice_${now.millisecondsSinceEpoch}_${widget.material!.id}',
                            materialId: widget.material!.id,
                            practicedAt: now,
                            durationMs: durationMs,
                            repeatCount: 0,
                            courseIndex: widget.courseIndex,
                          ),
                        );
                    if (!context.mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('練習履歴を保存しました')),
                    );
                  },
              child: const Text('練習終了・履歴を保存'),
            ),
          ),
          Slider(
            value: state.position.inMilliseconds.clamp(
              0,
              state.duration.inMilliseconds,
            ).toDouble(),
            max: state.duration.inMilliseconds > 0
                ? state.duration.inMilliseconds.toDouble()
                : 1,
            onChanged: state.duration > Duration.zero
                ? (value) => ref.read(playbackProvider.notifier).seek(
                      Duration(milliseconds: value.toInt()),
                    )
                : null,
          ),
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    final start = state.position;
                    setState(() => _loopStart = start);
                  },
                  child: const Text('Aを設定'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    final end = state.position;
                    setState(() => _loopEnd = end);
                  },
                  child: const Text('Bを設定'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _loopEnd > _loopStart
                ? () => ref.read(playbackProvider.notifier).setLoopRange(
                      _loopStart,
                      _loopEnd,
                    )
                : null,
            child: Text(
              'A-Bリピート: ${_loopStart.inSeconds}秒〜${_loopEnd.inSeconds}秒',
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(playbackProvider.notifier).clearLoopRange(),
            child: const Text('A-Bリピートを解除'),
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
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('字幕を表示'),
            value: _subtitleVisible,
            onChanged: (value) => setState(() => _subtitleVisible = value),
          ),
          if (_subtitleVisible)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _currentSubtitle(state.position),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
          if (state.error != null)
            Text(state.error!, style: const TextStyle(color: Colors.red)),
        ],
      ),
    );
  }

  String _currentSubtitle(Duration position) {
    final material = widget.material;
    if (material == null) {
      return '教材テキストがありません';
    }
    for (final segment in material.segments) {
      if (position.inMilliseconds >= segment.startSec * 1000 &&
          position.inMilliseconds <= segment.endSec * 1000) {
        return segment.text;
      }
    }
    return material.text?.isNotEmpty == true
        ? material.text!
        : '教材テキストがありません';
  }
}

class _RecordingTab extends ConsumerWidget {
  const _RecordingTab({required this.material});

  final LearningMaterial? material;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recording = ref.watch(recordingProvider);
    final pronunciation = ref.watch(pronunciationProvider);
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
                ? () async {
                    await ref.read(recordingProvider.notifier).stop();
                    final stopped =
                        ref.read(recordingProvider).value;
                    final rawPath = stopped?.path;
                    if (material != null && rawPath != null) {
                      final saved = await RecordingSaveService().save(
                        sourcePath: rawPath,
                        materialId: material!.id,
                      );
                      await ref
                          .read(recordingsProvider.notifier)
                          .add(saved);
                      ref.read(recordingProvider.notifier).markSaved(
                            recordingId: saved.id,
                            filePath: saved.filePath,
                          );
                    }
                  }
                : null,
            child: const Text('録音停止'),
          ),
          if (state.status == RecordingStatus.stopped &&
              state.path != null &&
              state.savedRecordingId != null &&
              state.savedFilePath != null &&
              material?.sourceAudioPath.isNotEmpty == true &&
              material?.text?.isNotEmpty == true)
            FilledButton(
              onPressed: pronunciation.isLoading
                  ? null
                  : () async {
                final result =
                    await ref.read(pronunciationProvider.notifier).evaluate(
                  referenceText: material!.text!,
                  referenceAudioPath: material!.sourceAudioPath,
                  submittedAudioPath: state.savedFilePath!,
                );
                if (result != null && context.mounted) {
                  await ref
                      .read(pronunciationResultsProvider.notifier)
                      .add(
                    PronunciationResult(
                      id:
                          'result_${DateTime.now().millisecondsSinceEpoch}_${state.savedRecordingId}',
                      recordingId: state.savedRecordingId!,
                      materialId: material!.id,
                      submittedAt: DateTime.now(),
                      overallScore: result.overallScore,
                      pronunciationScore: result.pronunciationScore,
                      fluencyScore: result.fluencyScore,
                      intonationScore: result.intonationScore,
                      feedback: result.feedback,
                      script: result.script,
                      goodPoints: result.goodPoints
                          .map(
                            (point) => FeedbackPoint(
                              phrase: point.phrase,
                              category: point.category,
                              feedback: point.feedback,
                              advice: point.advice,
                            ),
                          )
                          .toList(growable: false),
                      developmentPoints: result.developmentPoints
                          .map(
                            (point) => FeedbackPoint(
                              phrase: point.phrase,
                              category: point.category,
                              feedback: point.feedback,
                              advice: point.advice,
                            ),
                          )
                          .toList(growable: false),
                    ),
                  );
                  if (!context.mounted) {
                    return;
                  }
                  Navigator.of(context).pushNamed(
                    PronunciationResultScreen.routeName,
                    arguments: result,
                  );
                }
              },
              child: const Text('発音を提出'),
            ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: state.status == RecordingStatus.recording
                ? () => ref.read(recordingProvider.notifier).cancel()
                : null,
            child: const Text('録音キャンセル'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pushNamed(
              RecordingListScreen.routeName,
            ),
            child: const Text('録音一覧'),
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
          if (recording.hasError)
            Text(
              recording.error.toString(),
              style: const TextStyle(color: Colors.red),
            ),
          if (pronunciation.hasError)
            Text(
              pronunciation.error.toString(),
              style: const TextStyle(color: Colors.red),
            ),
        ],
      ),
    );
  }
}
