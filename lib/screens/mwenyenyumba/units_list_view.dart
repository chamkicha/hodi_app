import '../../core/components/app_notification.dart';
import 'widgets/mwenyenyumba_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'services/mwenyenyumba_api_client.dart';

class UnitsListView extends StatefulWidget {
  const UnitsListView({super.key, this.initialPropertyId, this.createOnOpen = false, this.onOpenLeases});
  final String? initialPropertyId;
  final bool createOnOpen;
  bool get canCreateOnOpen => createOnOpen;
  final ValueChanged<String>? onOpenLeases;
  @override
  State<UnitsListView> createState() => _UnitsListViewState();
}

class _UnitsListViewState extends State<UnitsListView> {
  List<Map<String, dynamic>> properties = [], units = [], contractTypes = [];
  String? propertyId, sessionToken, error;
  String search = '', status = 'all';
  bool loading = true;
  int requestId = 0;
  bool didOpenCreate = false;
  MwenyenyumbaApiClient get api => MwenyenyumbaApiClient(context.read<AuthProvider>());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthProvider>().token;
    if (token != sessionToken) {
      sessionToken = token;
      properties = []; units = []; propertyId = widget.initialPropertyId;
      refresh();
    }
  }

  Future<void> refresh() async {
    final request = ++requestId;
    setState(() { loading = true; error = null; });
    try {
      final response = await api.request('GET', ['properties', 'list']);
      final raw = (response as Map)['data'];
      if (raw is! List) throw const FormatException('Invalid properties response');
      final nextProperties = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final selected = nextProperties.any((p) => '${p['id']}' == propertyId)
          ? propertyId : (nextProperties.isEmpty ? null : '${nextProperties.first['id']}');
      List<Map<String, dynamic>> nextUnits = [];
      if (selected != null) {
        final result = await api.request('GET', ['units', 'list', selected]);
        final data = (result as Map)['data'];
        if (data is! List) throw const FormatException('Invalid units response');
        nextUnits = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      if (!mounted || request != requestId) return;
      setState(() { properties = nextProperties; propertyId = selected; units = nextUnits; loading = false; });
      if (widget.createOnOpen && !didOpenCreate && selected != null) {
        didOpenCreate = true;
        WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) edit(); });
      }
    } catch (e) {
      if (!mounted || request != requestId) return;
      setState(() { loading = false; error = e.toString(); });
    }
  }

  Future<void> loadUnits(String id) async {
    final request = ++requestId;
    setState(() { propertyId = id; units = []; loading = true; error = null; });
    try {
      final result = await api.request('GET', ['units', 'list', id]);
      final data = (result as Map)['data'];
      if (data is! List) throw const FormatException('Invalid units response');
      if (!mounted || request != requestId) return;
      setState(() { units = data.map((e) => Map<String, dynamic>.from(e as Map)).toList(); loading = false; });
    } catch (e) {
      if (mounted && request == requestId) setState(() { loading = false; error = e.toString(); });
    }
  }

  void message(String text) {
    if (mounted) AppNotification.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> details(Map<String, dynamic> unit) async {
    try {
      final response = await api.request('GET', ['units', '${unit['id']}']);
      if (!mounted) return;
      final data = Map<String, dynamic>.from(response as Map);
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: Text('${data['name'] ?? 'Unit'}'),
        content: SizedBox(width: 400, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final field in <String, dynamic>{
            'Property': data['property_name'], 'Rent (TZS)': data['formatted_rent'],
            'Status': data['status'], 'Contract': data['contract_type'],
            'Language': data['contract_language'], 'Version': data['contract_version'],
            'Description': data['description'],
          }.entries) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('${field.key}: ${field.value ?? '—'}'))],
        ))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ));
    } catch (e) { message(e.toString()); }
  }

  Future<void> edit([Map<String, dynamic>? unit]) async {
    if (propertyId == null) return;
    Map<String, dynamic> existing = unit ?? {};
    try {
      if (unit != null) existing = Map<String, dynamic>.from(await api.request('GET', ['units', '${unit['id']}']) as Map);
      final result = await api.request('GET', ['v1', 'unit-contract-types']);
      contractTypes = ((result as Map)['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) { message(e.toString()); return; }
    if (!mounted) return;
    final name = TextEditingController(text: '${existing['name'] ?? ''}');
    final rent = TextEditingController(text: '${existing['rent_amount'] ?? ''}');
    final formKey = GlobalKey<FormState>();
    String currentStatus = '${existing['status'] ?? 'vacant'}';
    if (!['vacant', 'occupied', 'maintenance'].contains(currentStatus)) currentStatus = 'vacant';
    String language = '${existing['contract_language'] ?? 'sw'}';
    if (!['en', 'sw'].contains(language)) language = 'sw';
    String? typeId = existing['contract_type_id']?.toString();
    if (!contractTypes.any((t) => '${t['id']}' == typeId)) typeId = contractTypes.isEmpty ? null : '${contractTypes.first['id']}';
    bool saving = false;
    try {
      await showDialog<void>(context: context, barrierDismissible: false, builder: (dialogContext) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
        title: Text(unit == null ? 'Add unit' : 'Edit unit'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Form(key: formKey, child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            Text(properties.where((p) => '${p['id']}' == propertyId).map((p) => '${p['name']}').firstOrNull ?? ''),
            const SizedBox(height: 14),
            TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Unit name', border: OutlineInputBorder()), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a unit name' : null),
            const SizedBox(height: 12),
            TextFormField(controller: rent, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Rent (TZS)', border: OutlineInputBorder()), validator: (v) => double.tryParse(v ?? '') == null || double.parse(v!) < 0 ? 'Enter a valid rent amount' : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: currentStatus, decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()), items: ['vacant', 'occupied', 'maintenance'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(), onChanged: saving ? null : (v) => update(() => currentStatus = v!)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: typeId, decoration: const InputDecoration(labelText: 'Contract type', border: OutlineInputBorder()), items: contractTypes.map((t) => DropdownMenuItem(value: '${t['id']}', child: Text('${t['display_name']}'))).toList(), onChanged: saving ? null : (v) => update(() => typeId = v), validator: (v) => v == null ? 'Choose a contract type' : null),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: language, decoration: const InputDecoration(labelText: 'Contract language', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: 'sw', child: Text('Kiswahili')), DropdownMenuItem(value: 'en', child: Text('English'))], onChanged: saving ? null : (v) => update(() => language = v!)),
          ],
        )))),
        actions: [TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: saving ? null : () async {
            if (!formKey.currentState!.validate()) return;
            update(() => saving = true);
            try {
              await api.request(unit == null ? 'POST' : 'PUT', unit == null ? ['units'] : ['units', '${unit['id']}'], body: {
                if (unit == null) 'property_id': int.parse(propertyId!),
                'name': name.text.trim(), 'rent_amount': double.parse(rent.text),
                'status': currentStatus, 'contract_type_id': int.parse(typeId!), 'contract_language': language,
              });
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              message(unit == null ? 'Unit created' : 'Unit updated');
              loadUnits(propertyId!);
            } catch (e) { message(e.toString()); if (ctx.mounted) update(() => saving = false); }
          }, child: Text(saving ? 'Saving…' : 'Save'))],
      )));
    } finally { name.dispose(); rent.dispose(); }
  }

  Future<void> remove(Map<String, dynamic> unit) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete unit?'), content: Text('Delete ${unit['name']}? This may be restricted if it has active leases.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))],
    ));
    if (confirmed != true) return;
    try { await api.request('DELETE', ['units', '${unit['id']}']); message('Unit deleted'); await loadUnits(propertyId!); }
    catch (e) { message(e.toString()); }
  }

  String sortBy = 'default';

  @override
  Widget build(BuildContext context) {
    final shown = units.where((u) => (status == 'all' || (u['status'] ?? '').toString().toLowerCase() == status) &&
        mwJoin([u['name'], u['tenant_name']]).toLowerCase().contains(search.toLowerCase())).toList();
    if (sortBy == 'name') shown.sort((a,b) => mwValue(a['name']).toLowerCase().compareTo(mwValue(b['name']).toLowerCase()));
    if (sortBy == 'rent') shown.sort((a,b) => (num.tryParse(mwValue(b['rent_amount'])) ?? 0).compareTo(num.tryParse(mwValue(a['rent_amount'])) ?? 0));
    final occupied = units.where((u) => u['status'] == 'occupied').length;
    final vacant = units.where((u) => u['status'] == 'vacant').length;
    return MwPage(onRefresh: refresh, children: [
      MwSectionHeader(title: 'Units', subtitle: 'Manage availability, occupancy and rental prices.', actionLabel: 'Add unit', onAction: propertyId == null || loading ? null : () => edit(), onRefresh: refresh),
      DropdownButtonFormField<String>(key: ValueKey('property:${propertyId ?? ''}'), initialValue: properties.any((p) => p['id'].toString() == propertyId) ? propertyId : null,
        isExpanded: true, decoration: const InputDecoration(labelText: 'Property'),
        items: properties.map((p) => DropdownMenuItem(value: p['id'].toString(), child: Text(mwValue(p['name']), overflow: TextOverflow.ellipsis))).toList(),
        onChanged: loading ? null : (id) { if (id != null) loadUnits(id); }),
      if (!loading && error == null) MwPanel(child: Wrap(spacing: 18, runSpacing: 8, children: [Text('Total: ${units.length}'), Text('Occupied: $occupied'), Text('Vacant: $vacant')])),
      MwSearch(hint: 'Search units or tenants', onChange: (v) => setState(() => search = v)),
      MwFilterChips(options: const {'all':'All','vacant':'Vacant','occupied':'Occupied','maintenance':'Maintenance'}, selected: status, onChange: (v) => setState(() => status = v)),
      MwFilterPanel(active: (status != 'all' ? 1 : 0) + (sortBy != 'default' ? 1 : 0), onReset: () => setState(() { status = 'all'; sortBy = 'default'; }), filters: [
        MwSelect(label: 'Sort by', value: sortBy, options: const {'default':'Default order','name':'Name A–Z','rent':'Highest rent'}, onChange: (v) => setState(() => sortBy = v)),
      ]),
      if (loading || error != null) MwLoadState(loading: loading, error: error, retry: refresh)
      else MwCollection(emptyMessage: 'No units found', columns: const ['Rent','Tenant'], records: [
        for (final u in shown) MwRecord(title: mwValue(u['name']), subtitle: 'Rental unit', icon: Icons.apartment_rounded, status: (u['status'] ?? '').toString(),
          fields: {'Rent':'TZS ${mwValue(u['formatted_rent'] ?? u['rent_amount'])}', 'Tenant':mwValue(u['tenant_name'])},
          actions: [MwAction('View', Icons.visibility_outlined, () => details(u)), MwAction('Edit', Icons.edit_outlined, () => edit(u)),
            if (widget.onOpenLeases != null) MwAction('View / Add lease', Icons.description_outlined, () => widget.onOpenLeases!(u['id'].toString())),
            MwAction('Delete', Icons.delete_outline, () => remove(u))]),
      ]),
    ]);
  }

}
