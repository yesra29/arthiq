import 'models.dart';

class CategoryRule {
  const CategoryRule(this.category, this.keywords);
  final Category category;

  /// Lower-case keywords. Single words match whole tokens (and, when at least
  /// 5 letters long, token prefixes such as `swiggyinstamart`); multi-word
  /// keywords match as a phrase.
  final List<String> keywords;
}

/// Keyword/merchant rules for automatic categories (CLAUDE.md 1.3 step 6).
class CategoryRules {
  CategoryRules(this.rules);

  /// Best-effort seed; user-editable rules are a later feature.
  factory CategoryRules.defaults() => CategoryRules(const [
    CategoryRule(Category.food, [
      'swiggy',
      'zomato',
      'dominos',
      'mcdonalds',
      'kfc',
      'starbucks',
      'eatfit',
      'faasos',
    ]),
    CategoryRule(Category.travel, [
      'uber',
      'ola',
      'rapido',
      'irctc',
      'redbus',
      'makemytrip',
      'indigo',
      'goibibo',
    ]),
    CategoryRule(Category.shopping, [
      'amazon',
      'myntra',
      'flipkart',
      'ajio',
      'meesho',
      'nykaa',
    ]),
    CategoryRule(Category.groceries, [
      'bigbasket',
      'blinkit',
      'zepto',
      'dmart',
      'instamart',
    ]),
    CategoryRule(Category.entertainment, [
      'netflix',
      'spotify',
      'bookmyshow',
      'hotstar',
      'prime video',
    ]),
    CategoryRule(Category.bills, [
      'airtel',
      'jio',
      'vodafone',
      'bescom',
      'electricity',
      'broadband',
    ]),
    CategoryRule(Category.health, ['apollo', 'pharmeasy', '1mg', 'netmeds']),
  ]);

  final List<CategoryRule> rules;

  Category categorise(String? merchant) {
    if (merchant == null || merchant.trim().isEmpty) {
      return Category.uncategorised;
    }
    final tokens = merchant
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final phrase = ' ${tokens.join(' ')} ';
    for (final rule in rules) {
      for (final kw in rule.keywords) {
        if (kw.contains(' ')) {
          if (phrase.contains(' $kw ')) return rule.category;
        } else {
          for (final t in tokens) {
            if (t == kw || (kw.length >= 5 && t.startsWith(kw))) {
              return rule.category;
            }
          }
        }
      }
    }
    return Category.uncategorised;
  }
}
