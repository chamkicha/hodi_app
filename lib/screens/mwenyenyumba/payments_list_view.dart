import '../../core/components/app_notification.dart';
import 'widgets/mwenyenyumba_design.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'services/mwenyenyumba_access_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'services/mwenyenyumba_api_client.dart';

class PaymentsListView extends StatefulWidget {
  const PaymentsListView({super.key});
  @override
  State<PaymentsListView> createState() => _PaymentsListViewState();
}

class _PaymentsListViewState extends State<PaymentsListView> {
  List<Map<String, dynamic>> records = [];
  String? token, error;
  String search = '';
  bool loading = true;
  int page = 1, lastPage = 1, generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.watch<AuthProvider>().token;
    if (next != token) {
      token = next;
      records = [];
      load(1);
    }
  }

  Future<void> load(int target) async {
    final requestId = ++generation;
    setState(() { loading = true; error = null; });
    try {
      final response = await MwenyenyumbaApiClient(context.read<AuthProvider>()).request(
        'GET', ['v1', 'payments'], query: {'page': '$target', 'per_page': '25', if (search.trim().isNotEmpty) 'search': search.trim()},
      ) as Map;
      if (!mounted || requestId != generation) return;
      final data = response['data'];
      final meta = response['meta'];
      if (data is! List || meta is! Map) throw const FormatException('Invalid payments response');
      setState(() {
        records = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        page = (meta['current_page'] as num?)?.toInt() ?? target;
        lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        loading = false;
      });
    } catch (e) {
      if (!mounted || requestId != generation) return;
      if (kDebugMode) debugPrint('PAYMENTS LOAD ERROR: ${e is MwenyenyumbaAccessException ? '${e.code} (HTTP ${e.status})' : e.runtimeType}');
      setState(() { loading = false; error = _errorMessage(e); });
    }
  }

  String _errorMessage(Object e) {
    if (e is MwenyenyumbaAccessException) return e.message;
    return 'Unable to load payments. Please retry.';
  }

  Future<void> addPayment() async {
    try {
      final responses = await Future.wait([
        MwenyenyumbaApiClient(context.read<AuthProvider>()).request('GET', ['v1','records','leases'], query: {'per_page':'100'}),
        MwenyenyumbaApiClient(context.read<AuthProvider>()).request('GET', ['v1','payments','metadata']),
      ]);
      if (!mounted) return;
      final leases = (responses[0] as Map)['data'] as List;
      final metadata = (responses[1] as Map)['data'] as Map;
      final categories = metadata['categories'] as List;
      final sources = metadata['sources'] as List;
      if (leases.isEmpty || categories.isEmpty || sources.isEmpty) {
        AppNotification.of(context).showSnackBar(const SnackBar(content: Text('Configure leases, payment categories and sources before recording payments.')));
        return;
      }
      int? leaseId = (leases.first as Map)['id'] as int?;
      int? categoryId = (categories.first as Map)['id'] as int?;
      int? sourceId = (sources.first as Map)['id'] as int?;
      DateTime paymentDate = DateTime.now();
      final amount = TextEditingController();
      final reference = TextEditingController();
      final notes = TextEditingController();
      bool saving = false;
      try {
        await showDialog<void>(context: context, barrierDismissible: false, builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, update) => AlertDialog(
          title: const Text('Record payment'),
          content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<int>(initialValue: leaseId, isExpanded: true, decoration: const InputDecoration(labelText: 'Lease'),
              items: leases.map((v) => DropdownMenuItem<int>(value: (v as Map)['id'] as int, child: Text('${v['lease_no'] ?? 'Lease #${v['id']}'}', overflow: TextOverflow.ellipsis))).toList(),
              onChanged: saving ? null : (v) => update(() => leaseId = v)),
            DropdownButtonFormField<int>(initialValue: categoryId, isExpanded: true, decoration: const InputDecoration(labelText: 'Payment category'),
              items: categories.map((v) => DropdownMenuItem<int>(value: (v as Map)['id'] as int, child: Text('${v['name']}', overflow: TextOverflow.ellipsis))).toList(),
              onChanged: saving ? null : (v) => update(() => categoryId = v)),
            DropdownButtonFormField<int>(initialValue: sourceId, isExpanded: true, decoration: const InputDecoration(labelText: 'Payment source'),
              items: sources.map((v) => DropdownMenuItem<int>(value: (v as Map)['id'] as int, child: Text('${v['name']}', overflow: TextOverflow.ellipsis))).toList(),
              onChanged: saving ? null : (v) => update(() => sourceId = v)),
            TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Amount (TZS)')),
            TextField(controller: reference, decoration: const InputDecoration(labelText: 'Unique transaction reference', helperText: 'Use the actual transaction ID to prevent duplicates')),
            TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes (optional)')),
            TextButton.icon(onPressed: saving ? null : () async {
              final chosen = await showDatePicker(context: dialogContext, initialDate: paymentDate, firstDate: DateTime(2000), lastDate: DateTime.now());
              if (chosen != null) update(() => paymentDate = chosen);
            }, icon: const Icon(Icons.calendar_today), label: Text('Date: ${paymentDate.year}-${paymentDate.month.toString().padLeft(2,'0')}-${paymentDate.day.toString().padLeft(2,'0')}')),
          ]))),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: saving ? null : () async {
              final value = double.tryParse(amount.text.trim());
              if (value == null || value <= 0 || reference.text.trim().length < 6 || leaseId == null || categoryId == null || sourceId == null) {
                AppNotification.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount and a unique reference of at least 6 characters.'))); return;
              }
              update(() => saving = true);
              try {
                await MwenyenyumbaApiClient(context.read<AuthProvider>()).request('POST', ['v1','payments'], body: {
                  'lease_id':leaseId, 'payment_category_id':categoryId, 'payment_source_id':sourceId,
                  'amount':value, 'payment_date':'${paymentDate.year}-${paymentDate.month.toString().padLeft(2,'0')}-${paymentDate.day.toString().padLeft(2,'0')}',
                  'transaction_reference':reference.text.trim(), 'notes':notes.text.trim(),
                });
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                if (mounted) { AppNotification.of(context).showSnackBar(const SnackBar(content: Text('Payment recorded.'))); load(1); }
              } catch (e) {
                if (dialogContext.mounted) update(() => saving = false);
                if (mounted) AppNotification.of(context).showSnackBar(SnackBar(content: Text(_errorMessage(e))));
              }
            }, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save payment')),
          ],
        )));
      } finally { amount.dispose(); reference.dispose(); notes.dispose(); }
    } catch (e) {
      if (mounted) AppNotification.of(context).showSnackBar(SnackBar(content: Text('Unable to open payment form: ${_errorMessage(e)}')));
    }
  }

  Future<void> copyReceipt(Map<String, dynamic> payment) async {
    try {
      final result = await MwenyenyumbaApiClient(context.read<AuthProvider>()).request('GET', ['v1','payments','${payment['id']}','receipt']) as Map;
      final url = (result['data'] as Map)['url'] as String;
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) AppNotification.of(context).showSnackBar(const SnackBar(content: Text('Secure receipt link copied (valid for 7 days).')));
    } catch (e) {
      if (mounted) AppNotification.of(context).showSnackBar(SnackBar(content: Text('Receipt unavailable: ${_errorMessage(e)}')));
    }
  }

  String statusFilter = '', sortBy = 'default';

  @override
  Widget build(BuildContext context) {
    final statuses = mwOptions(records, 'status');
    final selected = statuses.contains(statusFilter) ? statusFilter : '';
    final shown = records.where((p) => selected.isEmpty || p['status'] == selected).toList();
    if (sortBy == 'date') shown.sort((a,b) => mwValue(b['payment_date']).compareTo(mwValue(a['payment_date'])));
    if (sortBy == 'amount') shown.sort((a,b) => (num.tryParse(mwValue(b['amount'])) ?? 0).compareTo(num.tryParse(mwValue(a['amount'])) ?? 0));
    return MwPage(onRefresh: () => load(page), children: [
      MwSectionHeader(title: 'Payments', subtitle: 'Recorded rent payments and receipt references.', actionLabel: 'Record payment', onAction: loading ? null : addPayment, onRefresh: () => load(page)),
      MwSearch(hint: 'Payment or lease reference', onChange: (v) => search = v, onSubmit: (_) => load(1), onSearch: () => load(1)),
      if (statuses.isNotEmpty) MwFilterChips(options: {'':'All on this page', for (final s in statuses) s:mwTitle(s)}, selected: selected, onChange: (v) => setState(() => statusFilter = v)),
      MwFilterPanel(active: (selected.isNotEmpty ? 1 : 0) + (sortBy != 'default' ? 1 : 0), onReset: () => setState(() { statusFilter = ''; sortBy = 'default'; }), filters: [
        MwSelect(label: 'Sort current page', value: sortBy, options: const {'default':'Default order','date':'Newest first','amount':'Highest amount'}, onChange: (v) => setState(() => sortBy = v)),
      ]),
      if (loading || error != null) MwLoadState(loading: loading, error: error, retry: () => load(page))
      else ...[
        MwCollection(emptyMessage: 'No payments found', columns: const ['Lease','Date','Amount'], records: [
          for (final p in shown) MwRecord(title: mwValue(p['payment_ref_no'] ?? 'Payment'), subtitle: 'Rent payment', icon: Icons.receipt_long_outlined,
            status: (p['status'] ?? '').toString(), fields: {'Lease':mwValue(p['lease_no'] ?? p['lease_id']), 'Date':mwValue(p['payment_date']), 'Amount':'TZS ${mwValue(p['amount'])}'},
            actions: [MwAction('Copy receipt', Icons.copy_outlined, () => copyReceipt(p))]),
        ]),
        if (lastPage > 1) MwPanel(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(tooltip: 'Previous page', onPressed: page > 1 ? () => load(page - 1) : null, icon: const Icon(Icons.chevron_left)),
          Text('Page $page of $lastPage'),
          IconButton(tooltip: 'Next page', onPressed: page < lastPage ? () => load(page + 1) : null, icon: const Icon(Icons.chevron_right)),
        ])),
      ],
    ]);
  }

}
