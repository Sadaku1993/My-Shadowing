import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/material.dart';

const _materialsKey = 'learning_materials_v1';

abstract interface class MaterialRepository {
  Future<List<LearningMaterial>> loadAll();
  Future<void> saveAll(List<LearningMaterial> materials);
}

class SharedPreferencesMaterialRepository implements MaterialRepository {
  SharedPreferencesMaterialRepository(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<List<LearningMaterial>> loadAll() async {
    final jsonText = _preferences.getString(_materialsKey);
    if (jsonText == null || jsonText.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(jsonText) as List<dynamic>;
    return decoded
        .map((item) => LearningMaterial.fromJson(
              Map<String, Object?>.from(item as Map<dynamic, dynamic>),
            ))
        .toList(growable: false);
  }

  @override
  Future<void> saveAll(List<LearningMaterial> materials) async {
    final jsonText = jsonEncode(materials.map((item) => item.toJson()).toList());
    final saved = await _preferences.setString(_materialsKey, jsonText);
    if (!saved) {
      throw const FormatException('教材一覧を端末へ保存できませんでした');
    }
  }
}

final materialRepositoryProvider = Provider<MaterialRepository>((ref) {
  throw StateError('SharedPreferencesの初期化が完了していません');
});
