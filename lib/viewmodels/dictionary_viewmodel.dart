import 'package:flutter/foundation.dart';
import '../core/utils/turkish.dart';
import '../data/models/word_model.dart';
import '../data/repositories/stats_repository.dart';
import '../data/repositories/word_repository.dart';

class DictionaryViewModel extends ChangeNotifier {
  final WordRepository wordRepository;
  final StatsRepository statsRepository;

  DictionaryViewModel({
    required this.wordRepository,
    required this.statsRepository,
  });

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<WordModel> _allWords = [];
  List<WordModel> _filteredWords = [];
  List<WordModel> get filteredWords => _filteredWords;
  List<WordModel> get allWords => _allWords;

  List<String> _categories = [];
  List<String> get categories => _categories;

  String _selectedCategory = 'Tümü';
  String get selectedCategory => _selectedCategory;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  Set<String> _favoriteIds = {};
  Set<String> get favoriteIds => _favoriteIds;

  bool isFavorite(String wordId) => _favoriteIds.contains(wordId);

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _allWords = [...await wordRepository.getAllWords()]
      ..sort((a, b) => compareTr(a.correct, b.correct));
    final cats = await wordRepository.getCategories();
    _categories = ['Tümü', ...cats];

    final stats = await statsRepository.getStats();
    _favoriteIds = stats.favoriteWordIds.toSet();

    _applyFilters();
    _isLoading = false;
    notifyListeners();
  }

  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    _applyFilters();
    notifyListeners();
  }

  void search(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void _applyFilters() {
    List<WordModel> result = List.from(_allWords);

    if (_selectedCategory != 'Tümü') {
      result = result.where((w) => w.category == _selectedCategory).toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = trFold(_searchQuery.trim());
      // Spelling matches first (correct, then wrong variants), meaning last.
      int rank(WordModel w) {
        if (trFold(w.correct).startsWith(q)) return 0;
        if (trFold(w.correct).contains(q)) return 1;
        if (w.wrongVariants.any((wv) => trFold(wv).contains(q))) return 2;
        if (trFold(w.meaning).contains(q)) return 3;
        return 9;
      }
      final ranked = [for (final w in result) (w, rank(w))]
          .where((e) => e.$2 < 9)
          .toList()
        ..sort((a, b) => a.$2.compareTo(b.$2));
      result = ranked.map((e) => e.$1).toList();
    }

    _filteredWords = result;
  }

  Future<void> toggleFavorite(String wordId) async {
    final isFav = await statsRepository.toggleFavorite(wordId);
    if (isFav) {
      _favoriteIds.add(wordId);
    } else {
      _favoriteIds.remove(wordId);
    }
    notifyListeners();
  }
}
