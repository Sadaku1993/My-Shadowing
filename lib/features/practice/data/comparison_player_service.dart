import 'package:just_audio/just_audio.dart';

class ComparisonPlayerService {
  ComparisonPlayerService({
    AudioPlayer? sourcePlayer,
    AudioPlayer? recordingPlayer,
  })  : _sourcePlayer = sourcePlayer ?? AudioPlayer(),
        _recordingPlayer = recordingPlayer ?? AudioPlayer();

  final AudioPlayer _sourcePlayer;
  final AudioPlayer _recordingPlayer;

  Future<void> loadSource(String path) => _sourcePlayer.setFilePath(path);

  Future<void> loadRecording(String path) =>
      _recordingPlayer.setFilePath(path);

  Future<void> playBoth() async {
    await Future.wait([
      _sourcePlayer.play(),
      _recordingPlayer.play(),
    ]);
  }

  Future<void> pauseBoth() async {
    await Future.wait([
      _sourcePlayer.pause(),
      _recordingPlayer.pause(),
    ]);
  }

  Future<void> stopBoth() async {
    await Future.wait([
      _sourcePlayer.stop(),
      _recordingPlayer.stop(),
    ]);
  }

  Future<void> dispose() async {
    await _sourcePlayer.dispose();
    await _recordingPlayer.dispose();
  }
}
