import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yazimi_karistirilan_kelimeler/core/config/app_config.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/word_model.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/quiz_session_model.dart';

void main() {
  test('WordModel json parsing and primaryWrong test', () {
    final word = WordModel.fromJson({
      'id': 'test1',
      'correct': 'Yalnız',
      'wrong_variants': ['Yanlız'],
      'category': 'Günlük Yaşam',
      'meaning': 'Tek başına',
      'example_sentence': 'Evde yalnız kaldım.',
      'tip': 'Yalından gelir',
    });

    expect(word.id, 'test1');
    expect(word.correct, 'Yalnız');
    expect(word.primaryWrong, 'Yanlız');
  });

  test('QuizResult accuracy calculation test', () {
    const result = QuizResult(
      mode: QuizGameMode.classic,
      totalQuestions: 10,
      correctCount: 8,
      wrongCount: 2,
      score: 120,
      comboMax: 4,
      wrongWords: [],
    );

    expect(result.accuracy, 80.0);
  });

  test('AppConfig and ApiEndpoints integration test', () {
    // Verify fallback defaults and endpoint composition
    expect(AppConfig.apiBaseUrl, isNotEmpty);
    expect(AppConfig.signalRHubUrl, contains('/gameHub'));
    expect(AppConfig.apiTimeoutMs, greaterThan(0));
  });

  test('All words in assets/data/words.json parse cleanly into WordModel', () {
    final file = File('assets/data/words.json');
    expect(file.existsSync(), isTrue);

    final rawJson = file.readAsStringSync();
    final list = jsonDecode(rawJson) as List<dynamic>;

    expect(list.length, greaterThanOrEqualTo(1100));

    for (final item in list) {
      final model = WordModel.fromJson(item as Map<String, dynamic>);
      expect(model.id, isNotEmpty);
      expect(model.correct, isNotEmpty);
      expect(model.wrongVariants, isNotEmpty);
      expect(model.primaryWrong, isNotEmpty);
    }
  });
}

