import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/word_model.dart';

class WordLocalDataSource {
  final String assetPath;
  List<WordModel>? _cachedWords;

  WordLocalDataSource({this.assetPath = 'assets/data/words.json'});

  Future<List<WordModel>> loadWords() async {
    if (_cachedWords != null) {
      return _cachedWords!;
    }

    try {
      final jsonString = await rootBundle.loadString(assetPath);
      final List<dynamic> jsonList = json.decode(jsonString) as List<dynamic>;

      _cachedWords = jsonList
          .map((item) => WordModel.fromJson(item as Map<String, dynamic>))
          .toList();

      return _cachedWords!;
    } catch (e) {
      // Fallback or rethrow
      throw Exception('Kelime listesi yüklenirken hata oluştu: $e');
    }
  }

  void clearCache() {
    _cachedWords = null;
  }
}
