import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rules = CategoryRules.defaults();
  Category c(String? m) => rules.categorise(m);

  test('spec examples', () {
    expect(c('SWIGGY FOOD'), Category.food);
    expect(c('Zomato'), Category.food);
    expect(c('UBER INDIA'), Category.travel);
    expect(c('Ola'), Category.travel);
    expect(c('rapido'), Category.travel);
    expect(c('Amazon Pay'), Category.shopping);
    expect(c('MYNTRA'), Category.shopping);
  });

  test('matches inside a VPA', () {
    expect(c('swiggy@icici'), Category.food);
    expect(c('swiggy.stores@axisbank'), Category.food);
  });

  test('keyword must be a whole word: "ola" does not match "cola"', () {
    expect(c('COLA CORNER'), Category.uncategorised);
    expect(c('OLAM FOODS'), Category.uncategorised);
  });

  test('longer keywords also match as a word prefix', () {
    expect(c('SWIGGYINSTAMART'), Category.food);
  });

  test('unknown, empty and null merchants are Uncategorised', () {
    expect(c('RANDOM SHOP'), Category.uncategorised);
    expect(c(''), Category.uncategorised);
    expect(c(null), Category.uncategorised);
  });

  test('custom rules replace defaults', () {
    final custom = CategoryRules([
      const CategoryRule(Category.health, ['acme clinic']),
    ]);
    expect(custom.categorise('ACME CLINIC PVT'), Category.health);
    expect(custom.categorise('swiggy'), Category.uncategorised);
  });
}
