import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

IconData categoryIcon(Category c) => switch (c.name) {
  'Food' => Icons.restaurant,
  'Travel' => Icons.directions_car,
  'Shopping' => Icons.shopping_bag,
  'Groceries' => Icons.local_grocery_store,
  'Bills' => Icons.receipt_long,
  'Entertainment' => Icons.movie,
  'Health' => Icons.favorite,
  'Transfer' => Icons.swap_horiz,
  _ => Icons.payments,
};

Color categoryColor(Category c) => switch (c.name) {
  'Food' => const Color(0xFFEA580C),
  'Travel' => const Color(0xFF2563EB),
  'Shopping' => const Color(0xFFDB2777),
  'Groceries' => const Color(0xFF16A34A),
  'Bills' => const Color(0xFF7C3AED),
  'Entertainment' => const Color(0xFFCA8A04),
  'Health' => const Color(0xFFDC2626),
  'Transfer' => const Color(0xFF64748B),
  _ => const Color(0xFF0E7C66),
};
