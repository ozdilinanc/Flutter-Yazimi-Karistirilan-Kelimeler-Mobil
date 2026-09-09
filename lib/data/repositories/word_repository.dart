import 'dart:math';
import '../datasources/word_local_data_source.dart';
import '../models/quiz_session_model.dart';
import '../models/word_model.dart';

class WordRepository {
  final WordLocalDataSource _localDataSource;
  final Random _random = Random();

  WordRepository({WordLocalDataSource? localDataSource})
      : _localDataSource = localDataSource ?? WordLocalDataSource();

  Future<List<WordModel>> getAllWords() async {
    return await _localDataSource.loadWords();
  }

  Future<List<String>> getCategories() async {
    final words = await getAllWords();
    final categories = words.map((w) => w.category).toSet().toList();
    categories.sort();
    return categories;
  }

  Future<WordModel?> getWordById(String id) async {
    final words = await getAllWords();
    try {
      return words.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<List<WordModel>> searchWords(String query) async {
    final words = await getAllWords();
    final cleanQuery = query.toLowerCase().trim();
    if (cleanQuery.isEmpty) return words;

    return words.where((w) {
      final matchCorrect = w.correct.toLowerCase().contains(cleanQuery);
      final matchWrong =
          w.wrongVariants.any((wv) => wv.toLowerCase().contains(cleanQuery));
      final matchMeaning = w.meaning.toLowerCase().contains(cleanQuery);
      return matchCorrect || matchWrong || matchMeaning;
    }).toList();
  }

  Future<List<QuizQuestion>> generateClassicQuestions({
    int count = 10,
    List<String>? specificWordIds,
  }) async {
    final allWords = await getAllWords();
    List<WordModel> pool;

    if (specificWordIds != null && specificWordIds.isNotEmpty) {
      pool = allWords.where((w) => specificWordIds.contains(w.id)).toList();
    } else {
      pool = List.from(allWords);
    }

    pool.shuffle(_random);
    final selectedWords = pool.take(count).toList();

    return selectedWords.map((word) {
      final wrong = word.primaryWrong;
      // Randomize whether correct is index 0 or 1
      final isCorrectFirst = _random.nextBool();
      final options = isCorrectFirst
          ? [word.correct, wrong]
          : [wrong, word.correct];
      final correctIndex = isCorrectFirst ? 0 : 1;

      return QuizQuestion(
        word: word,
        questionText: 'Doğru yazılışı hangisidir?',
        options: options,
        correctOptionIndex: correctIndex,
      );
    }).toList();
  }

  Future<List<QuizQuestion>> generateTrueFalseQuestions({
    int count = 10,
    List<String>? specificWordIds,
  }) async {
    final allWords = await getAllWords();
    List<WordModel> pool;

    if (specificWordIds != null && specificWordIds.isNotEmpty) {
      pool = allWords.where((w) => specificWordIds.contains(w.id)).toList();
    } else {
      pool = List.from(allWords);
    }

    pool.shuffle(_random);
    final selectedWords = pool.take(count).toList();

    return selectedWords.map((word) {
      // 50% chance to show correct, 50% chance to show wrong
      final showCorrect = _random.nextBool();
      final displayedWord = showCorrect ? word.correct : word.primaryWrong;

      return QuizQuestion(
        word: word,
        questionText: 'Bu sözcüğün yazımı DOĞRU mu, YANLIŞ mı?',
        options: [displayedWord],
        correctOptionIndex: showCorrect ? 0 : 1, // 0: Doğru, 1: Yanlış
        isWordActuallyCorrect: showCorrect,
      );
    }).toList();
  }
}
