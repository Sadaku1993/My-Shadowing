import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/services/audio_player_service.dart';

const _unset = _Unset();

class _Unset {
  const _Unset();
}

final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  final service = AudioPlayerService();
  ref.onDispose(() => service.dispose());
  return service;
});

final playbackProvider =
    AsyncNotifierProvider<PlaybackNotifier, PlaybackState>(
  PlaybackNotifier.new,
);

enum PlaybackStatus { idle, loading, ready, playing, paused, stopped, error }

class PlaybackState {
  const PlaybackState({
    this.status = PlaybackStatus.idle,
    this.duration = Duration.zero,
    this.position = Duration.zero,
    this.speed = 1,
    this.loopStart,
    this.loopEnd,
    this.error,
  });

  final PlaybackStatus status;
  final Duration duration;
  final Duration position;
  final double speed;
  final Duration? loopStart;
  final Duration? loopEnd;
  final String? error;

  PlaybackState copyWith({
    PlaybackStatus? status,
    Duration? duration,
    Duration? position,
    double? speed,
    Object? loopStart = _unset,
    Object? loopEnd = _unset,
    String? error,
  }) {
    return PlaybackState(
      status: status ?? this.status,
      duration: duration ?? this.duration,
      position: position ?? this.position,
      speed: speed ?? this.speed,
      loopStart:
          loopStart == _unset ? this.loopStart : loopStart as Duration?,
      loopEnd: loopEnd == _unset ? this.loopEnd : loopEnd as Duration?,
      error: error,
    );
  }
}

class PlaybackNotifier extends AsyncNotifier<PlaybackState> {
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  Future<PlaybackState> build() async {
    final service = ref.read(audioPlayerServiceProvider);
    _positionSubscription = service.positionStream.listen((position) {
      state = AsyncData(state.value?.copyWith(position: position) ??
          const PlaybackState());
    });
    _durationSubscription = service.durationStream.listen((duration) {
      state = AsyncData(state.value?.copyWith(
            duration: duration ?? Duration.zero,
          ) ??
          const PlaybackState());
    });
    _playerStateSubscription = service.playerStateStream.listen((playerState) {
      final status = playerState.playing
          ? PlaybackStatus.playing
          : playerState.processingState == ProcessingState.ready
              ? PlaybackStatus.paused
              : playerState.processingState == ProcessingState.completed
                  ? PlaybackStatus.stopped
                  : state.value?.status ?? PlaybackStatus.idle;
      state = AsyncData(state.value?.copyWith(status: status) ??
          PlaybackState(status: status));
    });
    ref.onDispose(() {
      _positionSubscription?.cancel();
      _durationSubscription?.cancel();
      _playerStateSubscription?.cancel();
    });
    return const PlaybackState();
  }

  Future<void> load(String path) async {
    final service = ref.read(audioPlayerServiceProvider);
    state = const AsyncLoading();
    try {
      final duration = await service.load(path);
      state = AsyncData(PlaybackState(
        status: PlaybackStatus.ready,
        duration: duration ?? Duration.zero,
      ));
    } catch (error) {
      state = AsyncData(PlaybackState(
        status: PlaybackStatus.error,
        error: error.toString(),
      ));
    }
  }

  Future<void> play() async {
    await ref.read(audioPlayerServiceProvider).play();
  }

  Future<void> pause() async {
    await ref.read(audioPlayerServiceProvider).pause();
  }

  Future<void> stop() async {
    await ref.read(audioPlayerServiceProvider).stop();
  }

  Future<void> seek(Duration position) async {
    await ref.read(audioPlayerServiceProvider).seek(position);
  }

  Future<void> setSpeed(double speed) async {
    await ref.read(audioPlayerServiceProvider).setSpeed(speed);
    state = AsyncData(state.value?.copyWith(speed: speed) ??
        PlaybackState(speed: speed));
  }

  Future<void> setLoopRange(Duration start, Duration end) async {
    await ref.read(audioPlayerServiceProvider).setLoopRange(start, end);
    state = AsyncData(state.value?.copyWith(
          loopStart: start,
          loopEnd: end,
        ) ??
        PlaybackState(loopStart: start, loopEnd: end));
  }

  Future<void> clearLoopRange() async {
    await ref.read(audioPlayerServiceProvider).clearLoopRange();
    state = AsyncData(state.value?.copyWith(
          loopStart: null,
          loopEnd: null,
        ) ??
        const PlaybackState());
  }
}
