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

/// One side of a yes/no test: what to do, why, and a sentence showing it.
class RuleOutcome {
  final String title;
  final String note;
  final String example;

  const RuleOutcome({required this.title, required this.note, required this.example});

  factory RuleOutcome.fromJson(Map<String, dynamic> json) => RuleOutcome(
        title: json['title'] as String,
        note: json['note'] as String? ?? '',
        example: json['example'] as String? ?? '',
      );
}

/// A single yes/no question that decides the spelling.
class RuleDecision {
  final String question;
  final String? sample;
  final RuleOutcome yes;
  final RuleOutcome no;

  const RuleDecision({
    required this.question,
    this.sample,
    required this.yes,
    required this.no,
  });

  factory RuleDecision.fromJson(Map<String, dynamic> json) => RuleDecision(
        question: json['question'] as String,
        sample: json['sample'] as String?,
        yes: RuleOutcome.fromJson(json['yes'] as Map<String, dynamic>),
        no: RuleOutcome.fromJson(json['no'] as Map<String, dynamic>),
      );
}

/// Two columns of examples side by side ("Ayrı" | "Bitişik").
class RuleTable {
  final String left;
  final String right;
  final List<(String, String)> rows;

  const RuleTable({required this.left, required this.right, required this.rows});

  factory RuleTable.fromJson(Map<String, dynamic> json) => RuleTable(
        left: json['left'] as String,
        right: json['right'] as String,
        rows: (json['rows'] as List<dynamic>)
            .map((r) => ((r as List<dynamic>)[0] as String, r[1] as String))
            .toList(),
      );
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
  final RuleDecision? decision;
  final RuleTable? table;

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
    this.decision,
    this.table,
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
      decision: json['decision'] == null
          ? null
          : RuleDecision.fromJson(json['decision'] as Map<String, dynamic>),
      table: json['table'] == null
          ? null
          : RuleTable.fromJson(json['table'] as Map<String, dynamic>),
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
