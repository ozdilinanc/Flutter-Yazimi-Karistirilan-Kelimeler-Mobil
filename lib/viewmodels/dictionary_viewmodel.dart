import 'package:flutter/foundation.dart';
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

    _allWords = await wordRepository.getAllWords();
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
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((w) {
        final inCorrect = w.correct.toLowerCase().contains(q);
        final inWrong = w.wrongVariants.any((wv) => wv.toLowerCase().contains(q));
        final inMeaning = w.meaning.toLowerCase().contains(q);
        return inCorrect || inWrong || inMeaning;
      }).toList();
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
