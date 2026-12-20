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
  'Food' => const Color(0xFFD9622B),
  'Travel' => const Color(0xFF2F6F8F),
  'Shopping' => const Color(0xFFC2457A),
  'Groceries' => const Color(0xFF2E8B57),
  'Bills' => const Color(0xFF6D5BB5),
  'Entertainment' => const Color(0xFFB8941B),
  'Health' => const Color(0xFFC2352B),
  'Transfer' => const Color(0xFF6B7D74),
  _ => const Color(0xFF3E6B5A),
};
