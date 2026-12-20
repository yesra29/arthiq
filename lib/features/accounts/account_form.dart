// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/models.dart';

const bankChoices = <String, String>{
  'HDFC': 'HDFC Bank',
  'SBI': 'State Bank of India',
  'ICICI': 'ICICI Bank',
  'AXIS': 'Axis Bank',
  'KOTAK': 'Kotak Mahindra Bank',
  'PNB': 'Punjab National Bank',
  'BOI': 'Bank of India',
  'CANARA': 'Canara Bank',
  'UNION': 'Union Bank',
  'IDFC': 'IDFC FIRST Bank',
  'INDIAN': 'Indian Bank',
  'YES': 'YES Bank',
  'PAYTM': 'Paytm Payments Bank',
};

/// Asks for an account and returns it (id 0, to be assigned by the
/// repository), or null if cancelled. Only the last 4 digits are kept; the
/// full number typed here is never stored.
Future<Account?> showAccountForm(
  BuildContext context, {
  bool offerDefaultUpi = true,
}) {
  return showDialog<Account>(
    context: context,
    builder: (_) => _AccountDialog(offerDefaultUpi: offerDefaultUpi),
  );
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({required this.offerDefaultUpi});
  final bool offerDefaultUpi;

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  final _nickname = TextEditingController();
  final _number = TextEditingController();
  String? _bank;
  String _currency = kDefaultCurrency;
  bool _defaultUpi = false;
  String? _error;

  @override
  void dispose() {
    _nickname.dispose();
    _number.dispose();
    super.dispose();
  }

  void _save() {
    final nick = _nickname.text.trim();
    if (nick.isEmpty) {
      setState(() => _error = 'Give the account a nickname');
      return;
    }
    try {
      final a = Account.fromNumber(
        id: 0,
        nickname: nick,
        accountNumber: _number.text,
        bank: _bank,
        isDefaultUpi: _defaultUpi,
        currency: _currency,
      );
      Navigator.pop(context, a);
    } on ArgumentError {
      setState(
        () => _error = 'Enter the account number or at least its last 4 digits',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add account'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nickname,
              decoration: InputDecoration(
                labelText: 'Nickname',
                hintText: 'e.g. Salary account',
              ),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _number,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Account number or last 4 digits',
                helperText: 'Only the last 4 digits are saved',
              ),
            ),
            SizedBox(height: 12.h),
            DropdownButtonFormField<String?>(
              initialValue: _bank,
              decoration: InputDecoration(labelText: 'Bank (optional)'),
              items: [
                DropdownMenuItem(value: null, child: Text('Not sure')),
                for (final e in bankChoices.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _bank = v),
            ),
            SizedBox(height: 12.h),
            DropdownButtonFormField<String>(
              key: Key('account-currency'),
              initialValue: _currency,
              decoration: InputDecoration(labelText: 'Account currency'),
              items: [
                for (final c in Currency.all)
                  DropdownMenuItem(
                    value: c.code,
                    child: Text('${c.code} · ${c.name}'),
                  ),
              ],
              onChanged: (v) => setState(() => _currency = v ?? _currency),
            ),
            if (widget.offerDefaultUpi)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Default for UPI'),
                subtitle: Text('Used when a UPI notification names no account'),
                value: _defaultUpi,
                onChanged: (v) => setState(() => _defaultUpi = v),
              ),
            if (_error != null)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: Text('Add')),
      ],
    );
  }
}
