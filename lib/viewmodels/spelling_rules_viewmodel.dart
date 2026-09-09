import 'package:flutter/foundation.dart';
import '../data/models/spelling_rule_model.dart';
import '../data/repositories/spelling_rules_repository.dart';

class SpellingRulesViewModel extends ChangeNotifier {
  final SpellingRulesRepository repository;

  SpellingRulesViewModel({required this.repository});

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<SpellingRuleModel> _rules = [];
  List<SpellingRuleModel> _filteredRules = [];
  List<SpellingRuleModel> get rules => _filteredRules;

  List<String> _categories = [];
  List<String> get categories => _categories;

  String _selectedCategory = 'Tümü';
  String get selectedCategory => _selectedCategory;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  Future<void> loadRules() async {
    _isLoading = true;
    notifyListeners();

    _rules = await repository.getAllRules();
    final cats = await repository.getCategories();
    _categories = ['Tümü', ...cats];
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
    List<SpellingRuleModel> list = List.from(_rules);

    if (_selectedCategory != 'Tümü') {
      list = list.where((r) => r.category == _selectedCategory).toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((r) {
        return r.title.toLowerCase().contains(q) ||
            r.summary.toLowerCase().contains(q) ||
            r.formula.toLowerCase().contains(q);
      }).toList();
    }

    _filteredRules = list;
  }
}
