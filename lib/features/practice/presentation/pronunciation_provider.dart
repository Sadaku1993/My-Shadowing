import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pronunciation_api_service.dart';

final pronunciationApiServiceProvider = Provider<PronunciationApiService>(
  (ref) => PronunciationApiService(),
);

final pronunciationProvider =
    AsyncNotifierProvider<PronunciationNotifier, PronunciationResponseDto?>(
  PronunciationNotifier.new,
);

class PronunciationNotifier
    extends AsyncNotifier<PronunciationResponseDto?> {
  @override
  Future<PronunciationResponseDto?> build() async => null;

  Future<PronunciationResponseDto?> evaluate({
    required String referenceText,
    required String referenceAudioPath,
    required String submittedAudioPath,
  }) async {
    state = const AsyncLoading();
    try {
      final result =
          await ref.read(pronunciationApiServiceProvider).evaluate(
        referenceText: referenceText,
        referenceAudioPath: referenceAudioPath,
        submittedAudioPath: submittedAudioPath,
      );
      state = AsyncData(result);
      return result;
    } on PronunciationApiException catch (error) {
      state = AsyncError(error, StackTrace.current);
      return null;
    } catch (error) {
      state = AsyncError(error, StackTrace.current);
      return null;
    }
  }
}
