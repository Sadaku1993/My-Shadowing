import 'package:just_audio/just_audio.dart';

class AudioPlayerService {
  AudioPlayerService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  Future<Duration?> load(String path) async {
    return _player.setFilePath(path);
  }

  Future<void> play() => _player.play();

  Future<void> pause() => _player.pause();

  Future<void> stop() => _player.stop();

  Stream<Duration> get positionStream => _player.positionStream;

  Stream<Duration?> get durationStream => _player.durationStream;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setSpeed(double speed) async {
    if (speed < 0.5 || speed > 2.0) {
      throw ArgumentError.value(speed, 'speed', '速度は0.5〜2.0倍です');
    }
    await _player.setSpeed(speed);
  }

  Future<void> setLoopRange(Duration start, Duration end) async {
    if (start < Duration.zero || end <= start) {
      throw ArgumentError('A-B区間が不正です');
    }
    await _player.setClip(start: start, end: end);
    await _player.setLoopMode(LoopMode.one);
    await _player.seek(start);
  }

  Future<void> clearLoopRange() async {
    await _player.setClip();
    await _player.setLoopMode(LoopMode.off);
  }

  Future<void> dispose() => _player.dispose();
}
