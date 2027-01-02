import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/practice_record.dart';

const _practiceRecordsKey = 'practice_records_v1';

abstract interface class PracticeRecordRepository {
  Future<List<PracticeRecord>> loadAll();
  Future<void> saveAll(List<PracticeRecord> records);
}

class SharedPreferencesPracticeRecordRepository
    implements PracticeRecordRepository {
  SharedPreferencesPracticeRecordRepository(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<List<PracticeRecord>> loadAll() async {
    final jsonText = _preferences.getString(_practiceRecordsKey);
    if (jsonText == null || jsonText.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(jsonText) as List<dynamic>;
    return decoded
        .map((item) => PracticeRecord.fromJson(
              Map<String, Object?>.from(item as Map<dynamic, dynamic>),
            ))
        .toList(growable: false);
  }

  @override
  Future<void> saveAll(List<PracticeRecord> records) async {
    final saved = await _preferences.setString(
      _practiceRecordsKey,
      jsonEncode(records.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw const FormatException('練習履歴を端末へ保存できませんでした');
    }
  }
}

final practiceRecordRepositoryProvider =
    Provider<PracticeRecordRepository>((ref) {
  throw StateError('SharedPreferencesの初期化が完了していません');
});
