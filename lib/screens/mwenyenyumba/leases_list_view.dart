import '../../core/components/app_notification.dart';
import 'widgets/mwenyenyumba_design.dart';
import 'utils/display_format.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'services/mwenyenyumba_api_client.dart';

class LeasesListView extends StatefulWidget {
  const LeasesListView({super.key, this.initialUnitId});
  final String? initialUnitId;
  @override
  State<LeasesListView> createState() => _LeasesListViewState();
}

class _LeasesListViewState extends State<LeasesListView> {
  List<Map<String, dynamic>> leases = [];
  String? token, error;
  String search = '', status = 'all';
  bool onlySelectedUnit = true;
  bool loading = true;
  int generation = 0;
  MwenyenyumbaApiClient get api => MwenyenyumbaApiClient(context.read<AuthProvider>());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.watch<AuthProvider>().token;
    if (next != token) { token = next; leases = []; refresh(); }
  }

  Future<void> refresh() async {
    final current = ++generation;
    setState(() { loading = true; error = null; });
    try {
      final response = await api.request('GET', ['leases', 'list']);
      final raw = (response as Map)['data'];
      if (raw is! List) throw const FormatException('Invalid lease response');
      final rows = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (!mounted || current != generation) return;
      setState(() { leases = rows; loading = false; });
    } catch (e) {
      if (!mounted || current != generation) return;
      setState(() { loading = false; error = e.toString(); });
    }
  }

  void notice(String text) {
    if (mounted) AppNotification.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String tenantName(Map<String, dynamic> lease) {
    final tenant = lease['tenant'];
    return tenant is Map ? '${tenant['name'] ?? 'Tenant'}' : 'Tenant #${lease['tenant_id']}';
  }

  String unitName(Map<String, dynamic> lease) {
    final unit = lease['unit'];
    return unit is Map ? '${unit['name'] ?? unit['unit_number'] ?? 'Unit'}' : 'Unit #${lease['unit_id']}';
  }

  Future<void> details(Map<String, dynamic> lease) async {
    try {
      final response = await api.request('GET', ['leases', '${lease['id']}']);
      if (!mounted) return;
      final raw = (response as Map)['data'];
      final record = raw is Map ? Map<String, dynamic>.from(raw) : lease;
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: Text('Lease ${record['lease_no'] ?? '#${record['id']}'}'),
        content: SizedBox(width: 430, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final item in <String, dynamic>{
            'Tenant': tenantName(record), 'Unit': unitName(record),
            'Start': displayDate(record['start_date']), 'End': displayDate(record['end_date']),
            'Rent (TZS)': record['rent_amount'], 'Total (TZS)': record['total_amount'],
            'Paid (TZS)': record['total_paid'], 'Balance (TZS)': record['balance'],
            'Status': record['status'], 'Payment': record['payment_status'],
          }.entries) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('${item.key}: ${item.value ?? '—'}')),
          ],
        ))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ));
    } catch (e) { notice(e.toString()); }
  }

  Future<void> edit([Map<String, dynamic>? lease]) async {
    try {
      final results = await Future.wait([
        api.request('GET', ['units', 'list']),
        api.request('GET', ['tenants', 'list']),
      ]);
      if (!mounted) return;
      final units = ((results[0] as Map)['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final tenants = ((results[1] as Map)['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (units.isEmpty || tenants.isEmpty) { notice('Create a unit and tenant before adding a lease.'); return; }
      Map<String, dynamic> existing = lease ?? {};
      if (lease != null) {
        final response = await api.request('GET', ['leases', '${lease['id']}']);
        if (!mounted) return;
        existing = Map<String, dynamic>.from((response as Map)['data'] as Map);
      }
      String? unitId = '${existing['unit_id'] ?? widget.initialUnitId ?? units.first['id']}';
      String? tenantId = '${existing['tenant_id'] ?? tenants.first['id']}';
      if (!units.any((u) => '${u['id']}' == unitId)) unitId = '${units.first['id']}';
      if (!tenants.any((t) => '${t['id']}' == tenantId)) tenantId = '${tenants.first['id']}';
      final rent = TextEditingController(text: '${existing['rent_amount'] ?? ''}');
      final total = TextEditingController(text: '${existing['total_amount'] ?? ''}');
      final discount = TextEditingController(text: '${existing['discount'] ?? 0}');
      DateTime start = DateTime.tryParse('${existing['start_date'] ?? ''}') ?? DateTime.now();
      DateTime end = DateTime.tryParse('${existing['end_date'] ?? ''}') ?? DateTime.now().add(const Duration(days: 365));
      final key = GlobalKey<FormState>();
      bool saving = false;
      String date(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      try {
        await showDialog<void>(context: context, barrierDismissible: false, builder: (dialogContext) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
          title: Text(lease == null ? 'Create lease' : 'Edit lease'),
          content: SizedBox(width: 460, child: SingleChildScrollView(child: Form(key: key, child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(initialValue: unitId, isExpanded: true, decoration: const InputDecoration(labelText: 'Unit', border: OutlineInputBorder()), items: units.map((u) => DropdownMenuItem(value: '${u['id']}', child: Text('${u['name'] ?? u['unit_number'] ?? 'Unit #${u['id']}'}', overflow: TextOverflow.ellipsis))).toList(), onChanged: saving ? null : (v) => update(() => unitId = v)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: tenantId, isExpanded: true, decoration: const InputDecoration(labelText: 'Tenant', border: OutlineInputBorder()), items: tenants.map((t) => DropdownMenuItem(value: '${t['id']}', child: Text('${t['name']}', overflow: TextOverflow.ellipsis))).toList(), onChanged: saving ? null : (v) => update(() => tenantId = v)),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: saving ? null : () async { final picked = await showDatePicker(context: ctx, initialDate: start, firstDate: DateTime(2000), lastDate: DateTime(2100)); if (picked != null) update(() => start = picked); }, icon: const Icon(Icons.calendar_today_outlined), label: Text('Start: ${date(start)}')),
            OutlinedButton.icon(onPressed: saving ? null : () async { final picked = await showDatePicker(context: ctx, initialDate: end, firstDate: DateTime(2000), lastDate: DateTime(2100)); if (picked != null) update(() => end = picked); }, icon: const Icon(Icons.event_outlined), label: Text('End: ${date(end)}')),
            const SizedBox(height: 12),
            TextFormField(controller: rent, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Rent amount (TZS)', border: OutlineInputBorder()), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'Enter valid rent' : null),
            const SizedBox(height: 12),
            TextFormField(controller: discount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Discount (TZS)', border: OutlineInputBorder()), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'Enter valid discount' : null),
            const SizedBox(height: 12),
            TextFormField(controller: total, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total contract amount (TZS)', border: OutlineInputBorder()), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'Enter valid total' : null),
          ])))),
          actions: [TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: saving ? null : () async {
              if (!key.currentState!.validate()) return;
              if (!end.isAfter(start)) { notice('End date must be after start date.'); return; }
              update(() => saving = true);
              try {
                await api.request(lease == null ? 'POST' : 'PUT', lease == null ? ['leases'] : ['leases', '${lease['id']}'], body: {
                  'unit_id': int.parse(unitId!), 'tenant_id': int.parse(tenantId!), 'start_date': date(start), 'end_date': date(end),
                  'rent_amount': double.parse(rent.text), 'discount': double.parse(discount.text), 'total_amount': double.parse(total.text),
                });
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                notice(lease == null ? 'Lease created' : 'Lease updated');
                refresh();
              } catch (e) { notice(e.toString()); if (ctx.mounted) update(() => saving = false); }
            }, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save'))],
        )));
      } finally { rent.dispose(); discount.dispose(); total.dispose(); }
    } catch (e) { notice(e.toString()); }
  }

  Future<void> remove(Map<String, dynamic> lease) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete lease?'), content: Text('Delete ${lease['lease_no'] ?? 'this lease'}? Existing payments or contract history may prevent deletion.'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))]));
    if (ok != true) return;
    try { await api.request('DELETE', ['leases', '${lease['id']}']); notice('Lease deleted'); refresh(); } catch (e) { notice(e.toString()); }
  }

  String paymentFilter = '', sortBy = 'default';

  @override
  Widget build(BuildContext context) {
    final paymentStatuses = mwOptions(leases, 'payment_status');
    final activePayment = paymentStatuses.contains(paymentFilter) ? paymentFilter : '';
    final filtered = leases.where((l) {
      if (onlySelectedUnit && widget.initialUnitId != null && l['unit_id'].toString() != widget.initialUnitId) return false;
      return (status == 'all' || (l['status'] ?? '').toString().toLowerCase() == status) &&
        (activePayment.isEmpty || l['payment_status'] == activePayment) &&
        mwJoin([l['lease_no'],tenantName(l),unitName(l)]).toLowerCase().contains(search.toLowerCase());
    }).toList();
    if (sortBy == 'end') filtered.sort((a,b) => mwValue(a['end_date']).compareTo(mwValue(b['end_date'])));
    return MwPage(onRefresh: refresh, children: [
      MwSectionHeader(title: 'Leases', subtitle: 'Manage rental contracts and their payment status.', actionLabel: 'New lease', onAction: loading ? null : () => edit(), onRefresh: refresh),
      MwSearch(hint: 'Search leases, tenants or units', onChange: (v) => setState(() => search = v)),
      if (widget.initialUnitId != null) MwPanel(padding: EdgeInsets.zero, child: SwitchListTile(title: const Text('Show leases for selected unit'), value: onlySelectedUnit, onChanged: (v) => setState(() => onlySelectedUnit = v))),
      MwFilterChips(options: const {'all':'All','active':'Active','expired':'Expired','terminated':'Terminated'}, selected: status, onChange: (v) => setState(() => status = v)),
      MwFilterPanel(active: (status != 'all' ? 1 : 0) + (activePayment.isNotEmpty ? 1 : 0) + (sortBy != 'default' ? 1 : 0), onReset: () => setState(() { paymentFilter = ''; status = 'all'; sortBy = 'default'; }), filters: [
        if (paymentStatuses.isNotEmpty) MwSelect(label: 'Payment status', value: activePayment, options: {'':'All statuses', for (final s in paymentStatuses) s:mwTitle(s)}, onChange: (v) => setState(() => paymentFilter = v)),
        MwSelect(label: 'Sort by', value: sortBy, options: const {'default':'Default order','end':'End date'}, onChange: (v) => setState(() => sortBy = v)),
      ]),
      if (loading || error != null) MwLoadState(loading: loading, error: error, retry: refresh)
      else MwCollection(emptyMessage: 'No leases found', columns: const ['Tenant','Unit','Start','End','Rent','Payment'], records: [
        for (final l in filtered) MwRecord(title: mwValue(l['lease_no'] ?? ('Lease #${l['id']}')), subtitle: mwJoin([tenantName(l),unitName(l)]),
          icon: Icons.description_outlined, status: (l['status'] ?? '').toString(),
          fields: {'Tenant':tenantName(l),'Unit':unitName(l),'Start':displayDate(l['start_date']),'End':displayDate(l['end_date']), 'Rent':'TZS ${displayAmount(l['rent_amount'])}', 'Payment':mwValue(l['payment_status'])},
          actions: [MwAction('View', Icons.visibility_outlined, () => details(l)), MwAction('Edit', Icons.edit_outlined, () => edit(l)), MwAction('Delete', Icons.delete_outline, () => remove(l))]),
      ]),
    ]);
  }

}
