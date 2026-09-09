import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/spelling_rule_model.dart';

class SpellingRulesLocalDataSource {
  final String assetPath;
  List<SpellingRuleModel>? _cachedRules;

  SpellingRulesLocalDataSource({
    this.assetPath = 'assets/data/spelling_rules.json',
  });

  Future<List<SpellingRuleModel>> loadRules() async {
    if (_cachedRules != null) return _cachedRules!;

    try {
      final jsonString = await rootBundle.loadString(assetPath);
      final List<dynamic> jsonList = json.decode(jsonString) as List<dynamic>;

      _cachedRules = jsonList
          .map((item) =>
              SpellingRuleModel.fromJson(item as Map<String, dynamic>))
          .toList();

      return _cachedRules!;
    } catch (e) {
      throw Exception('Yazım kuralları yüklenirken hata oluştu: $e');
    }
  }
}
