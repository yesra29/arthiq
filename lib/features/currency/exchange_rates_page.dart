// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/exchange.dart';
import '../../state/providers.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import 'currency_picker.dart';

/// Manual exchange rates. Nothing is fetched: Arthiq has no network access
/// for currency conversion, so every rate here was typed by the user.
class ExchangeRatesPage extends ConsumerWidget {
  const ExchangeRatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(exchangeRatesProvider).value ?? <ExchangeRate>[];
    final reporting = ref.watch(reportingCurrencyProvider);
    return Scaffold(
      appBar: AppBar(title: Text('Exchange rates')),
      floatingActionButton: FloatingActionButton.extended(
        key: Key('add-rate'),
        onPressed: () => _addRate(context, ref, reporting),
        icon: Icon(Icons.add),
        label: Text('Add rate'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 96.h),
        children: [
          Text(
            'Rates are entered by you and used to convert foreign-currency '
            'transactions into $reporting for totals and insights. A rate '
            'applies from its date onward. Saved conversions never change '
            'when you add later rates.',
            style: TextStyle(color: mutedGreen, fontSize: 13.sp),
          ),
          SizedBox(height: 12.h),
          if (rates.isEmpty)
            Padding(
              padding: EdgeInsets.all(24.w),
              child: Center(child: Text('No exchange rates yet')),
            ),
          for (final r in rates)
            Card(
              child: ListTile(
                title: Text(
                  '1 ${r.base} = ${formatRateE8(r.rateE8)} ${r.quote}',
                ),
                subtitle: Text('From ${formatDate(r.date)} · ${r.source}'),
                trailing: IconButton(
                  tooltip: 'Delete rate',
                  icon: Icon(Icons.delete_outline),
                  onPressed: () async {
                    await ref.read(exchangeRateRepoProvider).delete(r);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addRate(
    BuildContext context,
    WidgetRef ref,
    String reporting,
  ) async {
    final rate = await showDialog<ExchangeRate>(
      context: context,
      builder: (_) => _RateDialog(quote: reporting),
    );
    if (rate == null) return;
    await ref.read(exchangeRateRepoProvider).save(rate);
    await ref.read(conversionServiceProvider).apply();
  }
}

class _RateDialog extends StatefulWidget {
  const _RateDialog({required this.quote});
  final String quote;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  String _base = 'USD';
  late String _quote = widget.quote;
  DateTime _date = dayOf(DateTime.now());
  final _rate = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _save() {
    final e8 = parseRateE8(_rate.text);
    if (_base == _quote) {
      setState(() => _error = 'Choose two different currencies');
    } else if (e8 == null) {
      setState(() => _error = 'Enter a rate such as 84.25');
    } else {
      Navigator.pop(
        context,
        ExchangeRate(base: _base, quote: _quote, rateE8: e8, date: _date),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add exchange rate'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: Key('rate-base'),
                    onPressed: () async {
                      final c = await pickCurrency(
                        context,
                        selected: _base,
                        title: 'From currency',
                      );
                      if (c != null) setState(() => _base = c);
                    },
                    child: Text('1 $_base'),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Text('='),
                ),
                Expanded(
                  child: OutlinedButton(
                    key: Key('rate-quote'),
                    onPressed: () async {
                      final c = await pickCurrency(
                        context,
                        selected: _quote,
                        title: 'To currency',
                      );
                      if (c != null) setState(() => _quote = c);
                    },
                    child: Text(_quote),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            TextField(
              key: Key('rate-value'),
              controller: _rate,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Rate',
                helperText: '1 $_base = ? $_quote',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Effective from ${formatDate(_date)}'),
              trailing: Icon(Icons.calendar_today),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _date = dayOf(d));
              },
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        FilledButton(
          key: Key('rate-save'),
          onPressed: _save,
          child: Text('Save'),
        ),
      ],
    );
  }
}
