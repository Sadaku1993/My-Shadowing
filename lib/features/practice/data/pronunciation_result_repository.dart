import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/pronunciation_result.dart';

const _resultsKey = 'pronunciation_results_v1';

abstract interface class PronunciationResultRepository {
  Future<List<PronunciationResult>> loadAll();
  Future<void> saveAll(List<PronunciationResult> results);
}

class SharedPreferencesPronunciationResultRepository
    implements PronunciationResultRepository {
  SharedPreferencesPronunciationResultRepository(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<List<PronunciationResult>> loadAll() async {
    final jsonText = _preferences.getString(_resultsKey);
    if (jsonText == null || jsonText.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(jsonText) as List<dynamic>;
    return decoded
        .map((item) => PronunciationResult.fromJson(
              Map<String, Object?>.from(item as Map<dynamic, dynamic>),
            ))
        .toList(growable: false);
  }

  @override
  Future<void> saveAll(List<PronunciationResult> results) async {
    final saved = await _preferences.setString(
      _resultsKey,
      jsonEncode(results.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw const FormatException('添削結果を端末へ保存できませんでした');
    }
  }
}

final pronunciationResultRepositoryProvider =
    Provider<PronunciationResultRepository>((ref) {
  throw StateError('SharedPreferencesの初期化が完了していません');
});
