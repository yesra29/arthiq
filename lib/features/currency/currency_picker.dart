// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../ui/format.dart';

/// Lets the user choose one ISO 4217 currency. Returns its code, or null if
/// dismissed. [only] limits the choices (for example to two-decimal ones).
Future<String?> pickCurrency(
  BuildContext context, {
  String? selected,
  bool Function(Currency)? only,
  String title = 'Choose currency',
}) {
  final options = [
    for (final c in Currency.all)
      if (only == null || only(c)) c,
  ];
  return showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(title),
      children: [
        SizedBox(
          width: double.maxFinite,
          height: 420,
          child: ListView(
            children: [
              for (final c in options)
                ListTile(
                  key: Key('currency-${c.code}'),
                  dense: true,
                  title: Text(currencyLabel(c)),
                  trailing: c.code == selected ? Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, c.code),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
