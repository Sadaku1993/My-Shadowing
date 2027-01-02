import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/recording.dart';

const _recordingsKey = 'recordings_v1';

abstract interface class RecordingRepository {
  Future<List<Recording>> loadAll();
  Future<void> saveAll(List<Recording> recordings);
}

class SharedPreferencesRecordingRepository implements RecordingRepository {
  SharedPreferencesRecordingRepository(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<List<Recording>> loadAll() async {
    final jsonText = _preferences.getString(_recordingsKey);
    if (jsonText == null || jsonText.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(jsonText) as List<dynamic>;
    return decoded
        .map((item) => Recording.fromJson(
              Map<String, Object?>.from(item as Map<dynamic, dynamic>),
            ))
        .toList(growable: false);
  }

  @override
  Future<void> saveAll(List<Recording> recordings) async {
    final saved = await _preferences.setString(
      _recordingsKey,
      jsonEncode(recordings.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw const FormatException('録音一覧を端末へ保存できませんでした');
    }
  }
}

final recordingRepositoryProvider = Provider<RecordingRepository>((ref) {
  throw StateError('SharedPreferencesの初期化が完了していません');
});
