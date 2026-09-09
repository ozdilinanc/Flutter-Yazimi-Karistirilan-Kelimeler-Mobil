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
}

