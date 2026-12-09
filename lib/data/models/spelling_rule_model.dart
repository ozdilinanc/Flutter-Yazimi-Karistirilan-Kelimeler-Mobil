class RuleExample {
  final String sentence;
  final bool isCorrect;
  final String? correction;
  final String explanation;

  const RuleExample({
    required this.sentence,
    required this.isCorrect,
    this.correction,
    required this.explanation,
  });

  factory RuleExample.fromJson(Map<String, dynamic> json) {
    return RuleExample(
      sentence: json['sentence'] as String,
      isCorrect: json['is_correct'] as bool? ?? true,
      correction: json['correction'] as String?,
      explanation: json['explanation'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sentence': sentence,
      'is_correct': isCorrect,
      'correction': correction,
      'explanation': explanation,
    };
  }
}

class SpellingRuleModel {
  final String id;
  final String title;
  final String category;
  final String summary;
  final String formula;
  final String? tip;
  final List<RuleExample> examples;
  final String shortTitle;
  final List<RuleExample> exercises;

  /// One memorable wrong -> right pair, shown on the rule index.
  final String? pairWrong;
  final String? pairRight;

  const SpellingRuleModel({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.formula,
    this.tip,
    required this.examples,
    String? shortTitle,
    this.exercises = const [],
    this.pairWrong,
    this.pairRight,
  }) : shortTitle = shortTitle ?? title;

  factory SpellingRuleModel.fromJson(Map<String, dynamic> json) {
    return SpellingRuleModel(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String? ?? 'Genel',
      summary: json['summary'] as String? ?? '',
      formula: json['formula'] as String? ?? '',
      tip: json['tip'] as String?,
      examples: (json['examples'] as List<dynamic>?)
              ?.map((e) => RuleExample.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      shortTitle: json['short_title'] as String?,
      exercises: (json['exercises'] as List<dynamic>?)
              ?.map((e) => RuleExample.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      pairWrong: (json['pair'] as Map<String, dynamic>?)?['wrong'] as String?,
      pairRight: (json['pair'] as Map<String, dynamic>?)?['right'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'summary': summary,
      'formula': formula,
      'tip': tip,
      'examples': examples.map((e) => e.toJson()).toList(),
      'short_title': shortTitle,
      'exercises': exercises.map((e) => e.toJson()).toList(),
      if (pairWrong != null && pairRight != null)
        'pair': {'wrong': pairWrong, 'right': pairRight},
    };
  }
}
