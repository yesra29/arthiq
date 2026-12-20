// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';
import '../../statement/import_service.dart';
import '../../statement/models.dart';
import '../../statement/parser.dart';
import '../../statement/pdf_reader.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import '../accounts/account_form.dart';
import '../currency/currency_picker.dart';

enum _Step { idle, working, error, preview, done }

/// Imports a bank statement PDF. The file is read into memory only, parsed on
/// the device, previewed, and written only after the user confirms.
class StatementImportPage extends ConsumerStatefulWidget {
  const StatementImportPage({super.key});

  @override
  ConsumerState<StatementImportPage> createState() => _State();
}

class _State extends ConsumerState<StatementImportPage> {
  _Step _step = _Step.idle;
  String? _error;
  Uint8List? _bytes;
  ParsedStatement? _statement;
  Account? _account;
  String? _currency;
  ImportPlan? _plan;
  final _addAnyway = <String>{};
  final _link = <String>{};
  ImportResult? _result;

  @override
  void dispose() {
    _wipe();
    super.dispose();
  }

  /// Drops the PDF bytes (zeroed first) and everything parsed from them.
  void _wipe() {
    final b = _bytes;
    if (b != null) b.fillRange(0, b.length, 0);
    _bytes = null;
  }

  Future<void> _pick() async {
    setState(() {
      _step = _Step.working;
      _error = null;
    });
    try {
      final picked = await ref
          .read(queueApiProvider)
          .pickStatementPdf(kMaxStatementBytes);
      if (!mounted) return;
      if (picked == null) {
        setState(() => _step = _Step.idle);
        return;
      }
      if (picked.error != null || picked.bytes == null) {
        _fail(
          picked.error == 'too_large'
              ? StatementException(StatementProblem.tooLarge).message
              : StatementException(StatementProblem.unreadable).message,
        );
        return;
      }
      _bytes = picked.bytes;
      await _read(null);
    } catch (_) {
      if (mounted) {
        _fail(StatementException(StatementProblem.unreadable).message);
      }
    }
  }

  Future<void> _read(String? password) async {
    final bytes = _bytes;
    if (bytes == null) return;
    setState(() => _step = _Step.working);
    try {
      final pages = await ref
          .read(statementReaderProvider)
          .read(bytes, password: password);
      final parsed = StatementParser().parse(pages);
      _wipe();
      if (!mounted) return;
      final accounts = await ref.read(accountRepoProvider).watch().first;
      if (!mounted) return;
      Account? match;
      if (parsed.last4 != null) {
        for (final a in accounts) {
          if (a.last4 == parsed.last4) match = a;
        }
      }
      _statement = parsed;
      _account = match;
      _currency = parsed.currency;
      _addAnyway.clear();
      _link.clear();
      await _replan();
    } on StatementException catch (e) {
      if (!mounted) return;
      if (e.problem == StatementProblem.passwordRequired ||
          e.problem == StatementProblem.wrongPassword) {
        final pw = await _askPassword(
          e.problem == StatementProblem.wrongPassword,
        );
        if (pw == null) {
          _wipe();
          if (mounted) setState(() => _step = _Step.idle);
        } else if (mounted) {
          await _read(pw);
        }
        return;
      }
      _wipe();
      _fail(e.message);
    } catch (_) {
      _wipe();
      if (mounted) {
        _fail(StatementException(StatementProblem.unreadable).message);
      }
    }
  }

  Future<String?> _askPassword(bool wrong) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('PDF password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (wrong) Text('That password did not work. Try again.'),
            TextField(
              key: Key('statement-password'),
              controller: c,
              obscureText: true,
              autofocus: true,
              decoration: InputDecoration(
                helperText: 'Used once, kept only in memory.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),
          FilledButton(
            key: Key('statement-password-ok'),
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text('Open'),
          ),
        ],
      ),
    ).whenComplete(c.dispose);
  }

  void _fail(String message) {
    setState(() {
      _error = message;
      _step = _Step.error;
    });
  }

  Future<void> _replan() async {
    final s = _statement, a = _account, c = _currency;
    if (s == null || a == null || c == null) {
      setState(() {
        _plan = null;
        _step = _Step.preview;
      });
      return;
    }
    final plan = await ref
        .read(statementImportServiceProvider)
        .plan(s, account: a, currency: c);
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _step = _Step.preview;
    });
  }

  Future<void> _commit() async {
    final plan = _plan;
    if (plan == null) return;
    setState(() => _step = _Step.working);
    try {
      final r = await ref
          .read(statementImportServiceProvider)
          .commit(plan, addAnyway: _addAnyway, linkTransfers: _link);
      await ref.read(conversionServiceProvider).apply();
      if (!mounted) return;
      setState(() {
        _result = r;
        _step = _Step.done;
      });
    } catch (_) {
      if (mounted) _fail('The import could not be saved. Nothing was changed.');
    }
  }

  Future<void> _createAccount() async {
    final s = _statement;
    final a = await showAccountForm(context, offerDefaultUpi: false);
    if (a == null) return;
    final saved = await ref.read(accountRepoProvider).add(a);
    if (!mounted) return;
    _account = saved;
    _currency ??= s?.currency;
    await _replan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Import statement')),
      body: switch (_step) {
        _Step.idle => _idle(),
        _Step.working => Center(child: CircularProgressIndicator()),
        _Step.error => _errorView(),
        _Step.preview => _preview(),
        _Step.done => _doneView(),
      },
    );
  }

  Widget _pad(List<Widget> children) => ListView(
    padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 32.h),
    children: children,
  );

  Widget _idle() => _pad([
    Text(
      'Import transactions from a bank statement PDF. HDFC, ICICI, SBI, '
      'Axis and Kotak layouts are recognised. Scanned (image-only) PDFs '
      'cannot be read.',
    ),
    SizedBox(height: 12.h),
    Text(
      'The file is read on this device and never uploaded. It is not saved '
      'anywhere; only the transactions you confirm are stored. Nothing is '
      'written until you press Import.',
      style: TextStyle(color: mutedGreen, fontSize: 13.sp),
    ),
    SizedBox(height: 20.h),
    FilledButton.icon(
      key: Key('pick-statement'),
      onPressed: _pick,
      icon: Icon(Icons.upload_file),
      label: Text('Choose PDF'),
    ),
  ]);

  Widget _errorView() => _pad([
    Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Text(
          _error ?? 'Something went wrong',
          key: Key('statement-error'),
        ),
      ),
    ),
    SizedBox(height: 12.h),
    FilledButton(
      key: Key('statement-retry'),
      onPressed: _pick,
      child: Text('Choose another PDF'),
    ),
  ]);

  Widget _preview() {
    final s = _statement!;
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final plan = _plan;
    final cur = _currency;
    final diff = s.differenceMinor;
    final money = cur ?? kDefaultCurrency;
    return _pad([
      Text(
        '${s.bankName} statement',
        style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w700),
      ),
      if (s.from != null)
        Text('${formatDate(s.from!)} to ${formatDate(s.to!)}'),
      Text(
        '${s.rows.length} transactions'
        '${s.skippedLines > 0 ? ' · ${s.skippedLines} lines skipped' : ''}',
      ),
      SizedBox(height: 8.h),
      if (s.openingMinor != null && s.closingMinor != null)
        Text(
          'Opening ${formatMoney(s.openingMinor!, money)} + credits '
          '${formatMoney(s.creditsMinor, money)} − debits '
          '${formatMoney(s.debitsMinor, money)} → closing '
          '${formatMoney(s.closingMinor!, money)}',
          style: TextStyle(fontSize: 13.sp),
        ),
      if (diff != null)
        Text(
          s.reconciles
              ? 'Totals match the statement.'
              : 'Totals differ from the statement by '
                    '${formatMoney(diff.abs(), money)}. Some rows may be '
                    'missing or misread; nothing has been adjusted.',
          key: Key('statement-reconcile'),
          style: TextStyle(
            color: s.reconciles ? mutedGreen : Colors.red.shade800,
            fontSize: 13.sp,
          ),
        ),
      if (s.mismatchedRows > 0)
        Text('${s.mismatchedRows} rows have a balance that does not follow.'),
      SizedBox(height: 16.h),
      if (accounts.isNotEmpty)
        DropdownButtonFormField<int>(
          key: Key('statement-account'),
          initialValue: _account?.id,
          decoration: InputDecoration(
            labelText:
                'Account'
                '${s.last4 != null ? ' (statement ····${s.last4})' : ''}',
          ),
          items: [
            for (final a in accounts)
              DropdownMenuItem(
                value: a.id,
                child: Text('${a.nickname} ····${a.last4}'),
              ),
          ],
          onChanged: (id) {
            _account = accounts.firstWhere((a) => a.id == id);
            _addAnyway.clear();
            _link.clear();
            _replan();
          },
        ),
      TextButton(
        key: Key('statement-new-account'),
        onPressed: _createAccount,
        child: Text(
          'Add account'
          '${s.last4 != null ? ' ····${s.last4}' : ''}',
        ),
      ),
      ListTile(
        key: Key('statement-currency'),
        contentPadding: EdgeInsets.zero,
        title: Text(cur == null ? 'Confirm currency' : 'Currency: $cur'),
        subtitle: Text(
          cur == null
              ? 'The statement does not say which currency it is in.'
              : (s.currency == null
                    ? 'Confirmed by you'
                    : 'Read from statement'),
        ),
        trailing: Icon(Icons.chevron_right),
        onTap: () async {
          final c = await pickCurrency(
            context,
            selected: cur,
            only: (c) => c.code != kUnknownCurrency,
          );
          if (c == null) return;
          _currency = c;
          _addAnyway.clear();
          _link.clear();
          await _replan();
        },
      ),
      if (plan != null) ...[
        SizedBox(height: 8.h),
        Text(
          '${plan.toCreate} new · ${plan.toMerge} matched to captured '
          'transactions · ${plan.alreadyImported} already imported · '
          '${plan.possibleDuplicates} possible duplicates',
          key: Key('statement-counts'),
        ),
        for (final i in plan.items)
          if (i.action == RowAction.possibleManualDuplicate)
            CheckboxListTile(
              key: Key('dup-${i.key}'),
              contentPadding: EdgeInsets.zero,
              value: _addAnyway.contains(i.key),
              title: Text(i.row.description, maxLines: 1),
              subtitle: Text(
                '${formatDate(i.row.date)} · '
                '${formatMoney(i.row.signedMinor, plan.currency, sign: true)} '
                '· looks like a transaction you added. Import anyway?',
              ),
              onChanged: (v) => setState(() {
                v == true ? _addAnyway.add(i.key) : _addAnyway.remove(i.key);
              }),
            ),
        for (final i in plan.items)
          if (i.transferPartner != null)
            CheckboxListTile(
              key: Key('link-${i.key}'),
              contentPadding: EdgeInsets.zero,
              value: _link.contains(i.key),
              title: Text('Treat as transfer: ${i.row.description}'),
              subtitle: Text(
                'Matches a transaction on another of your accounts. '
                'Transfers are not spending or income.',
              ),
              onChanged: (v) => setState(() {
                v == true ? _link.add(i.key) : _link.remove(i.key);
              }),
            ),
      ],
      SizedBox(height: 16.h),
      FilledButton(
        key: Key('statement-import'),
        onPressed: plan == null ? null : _commit,
        child: Text('Import'),
      ),
      if (_account == null || cur == null)
        Padding(
          padding: EdgeInsets.only(top: 8.h),
          child: Text(
            'Choose an account and confirm the currency to continue.',
            style: TextStyle(color: mutedGreen, fontSize: 13.sp),
          ),
        ),
    ]);
  }

  Widget _doneView() {
    final r = _result!;
    return _pad([
      Text(
        'Import complete',
        style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w700),
      ),
      SizedBox(height: 8.h),
      Text('${r.created} added', key: Key('statement-result')),
      Text('${r.merged} matched to existing transactions'),
      if (r.linkedTransfers > 0)
        Text('${r.linkedTransfers} linked as transfers'),
      Text('${r.skipped} skipped'),
      SizedBox(height: 16.h),
      FilledButton(
        key: Key('statement-done'),
        onPressed: () => Navigator.pop(context),
        child: Text('Done'),
      ),
    ]);
  }
}
