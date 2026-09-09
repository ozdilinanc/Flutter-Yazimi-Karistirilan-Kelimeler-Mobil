import '../datasources/spelling_rules_local_data_source.dart';
import '../models/spelling_rule_model.dart';

class SpellingRulesRepository {
  final SpellingRulesLocalDataSource _dataSource;

  SpellingRulesRepository({SpellingRulesLocalDataSource? dataSource})
      : _dataSource = dataSource ?? SpellingRulesLocalDataSource();

  Future<List<SpellingRuleModel>> getAllRules() async {
    return await _dataSource.loadRules();
  }

  Future<List<String>> getCategories() async {
    final rules = await getAllRules();
    final categories = rules.map((r) => r.category).toSet().toList();
    categories.sort();
    return categories;
  }

  Future<List<SpellingRuleModel>> searchRules(String query) async {
    final rules = await getAllRules();
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return rules;

    return rules.where((r) {
      final inTitle = r.title.toLowerCase().contains(q);
      final inSummary = r.summary.toLowerCase().contains(q);
      final inCategory = r.category.toLowerCase().contains(q);
      final inFormula = r.formula.toLowerCase().contains(q);
      return inTitle || inSummary || inCategory || inFormula;
    }).toList();
  }
}
