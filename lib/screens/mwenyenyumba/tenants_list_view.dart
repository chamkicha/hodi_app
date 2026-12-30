import '../../core/components/app_notification.dart';
import 'widgets/mwenyenyumba_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'services/mwenyenyumba_api_client.dart';

class TenantsListView extends StatefulWidget {
  const TenantsListView({super.key});
  @override
  State<TenantsListView> createState() => _TenantsListViewState();
}

class _TenantsListViewState extends State<TenantsListView> {
  List<Map<String, dynamic>> tenants = [];
  String? sessionToken, error;
  String search = '', filter = 'all';
  bool loading = true;
  int requestId = 0;
  MwenyenyumbaApiClient get api => MwenyenyumbaApiClient(context.read<AuthProvider>());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthProvider>().token;
    if (token != sessionToken) {
      sessionToken = token;
      tenants = [];
      refresh();
    }
  }

  Future<void> refresh() async {
    final id = ++requestId;
    setState(() { loading = true; error = null; });
    try {
      final response = await api.request('GET', ['tenants', 'list']);
      if (response is! Map || response['data'] is! List) throw const FormatException('Invalid tenants response');
      final data = (response['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (!mounted || id != requestId) return;
      setState(() { tenants = data; loading = false; });
    } catch (e) {
      if (!mounted || id != requestId) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  void notify(String text) {
    if (mounted) AppNotification.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> details(Map<String, dynamic> tenant) async {
    try {
      final response = await api.request('GET', ['tenants', '${tenant['id']}']);
      if (!mounted) return;
      final data = Map<String, dynamic>.from((response as Map)['data'] as Map);
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: Text('${data['name'] ?? 'Tenant'}'),
        content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final entry in <String, dynamic>{'Phone': data['phone'], 'Status': data['status'], 'Registered': data['created_at']}.entries)
            Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Text('${entry.key}: ${entry.value ?? '—'}')),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ));
    } catch (e) { notify(e.toString()); }
  }

  Future<void> edit([Map<String, dynamic>? tenant]) async {
    Map<String, dynamic> existing = tenant ?? {};
    if (tenant != null) {
      try {
        final response = await api.request('GET', ['tenants', '${tenant['id']}']);
        existing = Map<String, dynamic>.from((response as Map)['data'] as Map);
      } catch (e) { notify(e.toString()); return; }
    }
    if (!mounted) return;
    final name = TextEditingController(text: '${existing['name'] ?? ''}');
    final phone = TextEditingController(text: '${existing['phone'] ?? ''}');
    final form = GlobalKey<FormState>();
    String status = '${existing['status'] ?? 'active'}';
    if (status != 'active' && status != 'inactive') status = 'active';
    bool saving = false;
    try {
      await showDialog<void>(context: context, barrierDismissible: false, builder: (dialogContext) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: Text(tenant == null ? 'Add tenant' : 'Edit tenant'),
        content: SizedBox(width: 420, child: SingleChildScrollView(child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(controller: name, maxLength: 255, decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? 'Enter tenant name' : null),
          const SizedBox(height: 10),
          TextFormField(controller: phone, maxLength: 30, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number', border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? 'Enter phone number' : null),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(initialValue: status, decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: 'active', child: Text('Active')), DropdownMenuItem(value: 'inactive', child: Text('Inactive'))], onChanged: saving ? null : (v) => update(() => status = v!)),
        ])))),
        actions: [TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: saving ? null : () async {
            if (!form.currentState!.validate()) return;
            update(() => saving = true);
            try {
              await api.request(tenant == null ? 'POST' : 'PUT', tenant == null ? ['tenants'] : ['tenants', '${tenant['id']}'], body: {'name': name.text.trim(), 'phone': phone.text.trim(), 'status': status});
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              notify(tenant == null ? 'Tenant added successfully' : 'Tenant updated successfully');
              refresh();
            } catch (e) { notify(e.toString()); if (ctx.mounted) update(() => saving = false); }
          }, child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save'))],
      )));
    } finally { name.dispose(); phone.dispose(); }
  }

  Future<void> remove(Map<String, dynamic> tenant) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete tenant?'), content: Text('Delete ${tenant['name']}? Tenants with lease history cannot be deleted.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))],
    ));
    if (yes != true) return;
    try { await api.request('DELETE', ['tenants', '${tenant['id']}']); notify('Tenant deleted'); await refresh(); }
    catch (e) { notify(e.toString()); }
  }

  String sortBy = 'default';

  @override
  Widget build(BuildContext context) {
    final visible = tenants.where((t) => (filter == 'all' || (t['status'] ?? '').toString().toLowerCase() == filter) &&
        mwJoin([t['name'],t['phone']]).toLowerCase().contains(search.toLowerCase())).toList();
    if (sortBy == 'name') visible.sort((a,b) => mwValue(a['name']).toLowerCase().compareTo(mwValue(b['name']).toLowerCase()));
    final active = tenants.where((t) => t['status'] == 'active').length;
    return MwPage(onRefresh: refresh, children: [
      MwSectionHeader(title: 'Tenants', subtitle: 'Organize tenant contacts and records.', actionLabel: 'Add tenant', onAction: loading ? null : () => edit(), onRefresh: refresh),
      if (!loading && error == null) MwPanel(child: Wrap(spacing: 18, runSpacing: 8, children: [Text('Total: ${tenants.length}'), Text('Active: $active'), Text('Other: ${tenants.length-active}')])),
      MwSearch(hint: 'Search name or phone', onChange: (v) => setState(() => search = v)),
      MwFilterChips(options: const {'all':'All','active':'Active','inactive':'Inactive'}, selected: filter, onChange: (v) => setState(() => filter = v)),
      MwFilterPanel(active: (filter != 'all' ? 1 : 0) + (sortBy != 'default' ? 1 : 0), onReset: () => setState(() { filter = 'all'; sortBy = 'default'; }), filters: [
        MwSelect(label: 'Sort by', value: sortBy, options: const {'default':'Default order','name':'Name A–Z'}, onChange: (v) => setState(() => sortBy = v)),
      ]),
      if (loading || error != null) MwLoadState(loading: loading, error: error, retry: refresh)
      else MwCollection(emptyMessage: 'No tenants found', columns: const ['Phone'], records: [
        for (final t in visible) MwRecord(title: mwValue(t['name']), subtitle: 'Tenant', icon: Icons.person_outline, status: (t['status'] ?? '').toString(),
          fields: {'Phone':mwValue(t['phone'])},
          actions: [MwAction('View', Icons.visibility_outlined, () => details(t)), MwAction('Edit', Icons.edit_outlined, () => edit(t)), MwAction('Delete', Icons.delete_outline, () => remove(t))]),
      ]),
    ]);
  }

}
