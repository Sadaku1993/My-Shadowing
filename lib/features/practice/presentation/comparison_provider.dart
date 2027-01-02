import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/comparison_player_service.dart';

final comparisonPlayerServiceProvider = Provider<ComparisonPlayerService>(
  (ref) {
    final service = ComparisonPlayerService();
    ref.onDispose(() => service.dispose());
    return service;
  },
);

final comparisonProvider =
    NotifierProvider<ComparisonNotifier, ComparisonState>(
  ComparisonNotifier.new,
);

class ComparisonState {
  const ComparisonState({
    this.sourceLoaded = false,
    this.recordingLoaded = false,
    this.playing = false,
  });

  final bool sourceLoaded;
  final bool recordingLoaded;
  final bool playing;
}

class ComparisonNotifier extends Notifier<ComparisonState> {
  @override
  ComparisonState build() => const ComparisonState();

  Future<void> load(String sourcePath, String recordingPath) async {
    final service = ref.read(comparisonPlayerServiceProvider);
    await service.loadSource(sourcePath);
    await service.loadRecording(recordingPath);
    state = const ComparisonState(
      sourceLoaded: true,
      recordingLoaded: true,
    );
  }

  Future<void> playBoth() async {
    await ref.read(comparisonPlayerServiceProvider).playBoth();
    state = ComparisonState(
      sourceLoaded: state.sourceLoaded,
      recordingLoaded: state.recordingLoaded,
      playing: true,
    );
  }

  Future<void> pauseBoth() async {
    await ref.read(comparisonPlayerServiceProvider).pauseBoth();
    state = ComparisonState(
      sourceLoaded: state.sourceLoaded,
      recordingLoaded: state.recordingLoaded,
    );
  }

  Future<void> stopBoth() async {
    await ref.read(comparisonPlayerServiceProvider).stopBoth();
    state = ComparisonState(
      sourceLoaded: state.sourceLoaded,
      recordingLoaded: state.recordingLoaded,
    );
  }
}
