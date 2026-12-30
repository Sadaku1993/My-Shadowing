import 'package:flutter_test/flutter_test.dart';
import 'package:my_shadowing_app/core/services/audio_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('setSpeed accepts 0.5 to 2.0', () async {
    final service = AudioPlayerService();
    await service.setSpeed(0.5);
    await service.setSpeed(2.0);
    await service.dispose();
  });

  test('setSpeed rejects values outside supported range', () async {
    final service = AudioPlayerService();
    await expectLater(
      service.setSpeed(0.49),
      throwsArgumentError,
    );
    await expectLater(
      service.setSpeed(2.01),
      throwsArgumentError,
    );
    await service.dispose();
  });

  test('setLoopRange rejects invalid range', () async {
    final service = AudioPlayerService();
    await expectLater(
      service.setLoopRange(Duration.zero, Duration.zero),
      throwsArgumentError,
    );
    await expectLater(
      service.setLoopRange(
        const Duration(seconds: 2),
        const Duration(seconds: 1),
      ),
      throwsArgumentError,
    );
    await service.dispose();
  });
}
