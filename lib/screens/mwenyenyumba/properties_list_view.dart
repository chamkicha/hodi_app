import '../../core/components/app_notification.dart';
import 'widgets/mwenyenyumba_design.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import 'services/mwenyenyumba_api_client.dart';

class PropertiesListView extends StatefulWidget {
  const PropertiesListView({super.key, this.onOpenUnits, this.onAddUnit});
  final ValueChanged<String>? onOpenUnits, onAddUnit;
  @override
  State<PropertiesListView> createState() => _PropertiesListViewState();
}

class _PropertiesListViewState extends State<PropertiesListView> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;
  String search = '';
  String? sessionToken;
  int requestId = 0;
  MwenyenyumbaApiClient get api => MwenyenyumbaApiClient(context.read<AuthProvider>());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthProvider>().token;
    if (sessionToken != token) {
      sessionToken = token;
      items = [];
      refresh();
    }
  }

  Future<void> refresh() async {
    final id = ++requestId;
    setState(() { loading = true; error = null; });
    try {
      final response = await api.request('GET', ['properties', 'list']);
      if (response is! Map || response['data'] is! List) throw const FormatException('Invalid properties response');
      final rows = (response['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (!mounted || id != requestId) return;
      setState(() { items = rows; loading = false; });
    } catch (e) {
      if (!mounted || id != requestId) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  void notify(String message) {
    if (!mounted) return;
    AppNotification.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> details(Map<String, dynamic> item) async {
    final id = '${item['id']}';
    try {
      final responses = await Future.wait([
        api.request('GET', ['properties', id]),
        api.request('GET', ['units', 'list', id]),
      ]);
      if (!mounted) return;
      final raw = (responses[0] as Map)['data'];
      final record = raw is Map ? Map<String, dynamic>.from(raw) : item;
      final unitData = (responses[1] as Map)['data'];
      final units = unitData is List ? unitData : <dynamic>[];
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (pageContext) => InheritedTheme.captureAll(context, Scaffold(
        appBar: AppBar(title: Text('${record['name'] ?? 'Property'}')),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          Text('${record['name'] ?? 'Property'}', style: Theme.of(pageContext).textTheme.headlineSmall),
          const SizedBox(height: 12),
          for (final entry in <String, dynamic>{
            'Type': record['property_type_name'], 'Region': record['region_name'],
            'District': record['district_name'], 'Ward': record['ward_name'],
            'Street': record['street'], 'Status': record['status'],
            'Description': record['description'],
          }.entries) ListTile(dense: true, title: Text(entry.key), subtitle: Text('${entry.value ?? '—'}')),
          const Divider(),
          Row(children: [Expanded(child: Text('Units (${units.length})', style: Theme.of(pageContext).textTheme.titleLarge)),
            FilledButton.icon(onPressed: widget.onAddUnit == null ? null : () { Navigator.pop(pageContext); widget.onAddUnit?.call(id); },
              icon: const Icon(Icons.add), label: const Text('Add unit'))]),
          for (final u in units) ListTile(
            leading: const Icon(Icons.meeting_room_outlined),
            title: Text('${u['name'] ?? 'Unit'}'),
            subtitle: Text('${u['status'] ?? ''} • TZS ${u['formatted_rent'] ?? u['rent_amount'] ?? '—'}'),
            onTap: widget.onOpenUnits == null ? null : () { Navigator.pop(pageContext); widget.onOpenUnits?.call(id); },
          ),
          if (units.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No units yet. Add the first unit to this property.')),
        ]),
      ))));
    } catch (e) { notify(e.toString()); }
  }

  Future<void> edit([Map<String, dynamic>? item]) async {
    try {
    final lookup = await Future.wait([
      api.request('GET', ['v1', 'property-types']),
      api.request('GET', ['locations', 'regions']),
    ]);
    if (!mounted) return;
    List<Map<String, dynamic>> rows(dynamic data) => (data is Map ? data['data'] : data as List)
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map)).toList();
    final types = rows(lookup[0]);
    final regions = rows(lookup[1]);
    List<Map<String, dynamic>> districts = [], wards = [];
    String? typeId = item?['property_type_id']?.toString();
    String? regionId = item?['region_id']?.toString();
    String? districtId = item?['district_id']?.toString();
    String? wardId = item?['ward_id']?.toString();
    if (regionId != null && regionId.isNotEmpty) {
      districts = rows(await api.request('GET', ['locations', 'districts', regionId]));
    }
    if (districtId != null && districtId.isNotEmpty) {
      wards = rows(await api.request('GET', ['locations', 'wards', districtId]));
    }
    if (!mounted) return;
    final name = TextEditingController(text: '${item?['name'] ?? ''}');
    final street = TextEditingController(text: '${item?['street'] ?? ''}');
    final description = TextEditingController(text: '${item?['description'] ?? ''}');
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    try {
      await showDialog<void>(context: context, barrierDismissible: false, builder: (dialogContext) => StatefulBuilder(builder: (ctx, update) {
        Widget field(String label, TextEditingController controller, {bool numeric = false, bool required = true}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(controller: controller, keyboardType: numeric ? TextInputType.number : TextInputType.text,
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
            validator: (v) => required && (v == null || v.trim().isEmpty) ? 'Required' : numeric && int.tryParse(v ?? '') == null ? 'Enter a valid ID' : null),
        );
        Widget select(String label, String? value, List<Map<String, dynamic>> options, ValueChanged<String?> onChanged) {
          final valid = options.any((e) => '${e['id']}' == value) ? value : null;
          return Padding(padding: const EdgeInsets.only(bottom: 12), child: DropdownButtonFormField<String>(
            key: ValueKey('$label:$valid'), initialValue: valid, isExpanded: true,
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
            items: options.map((e) => DropdownMenuItem<String>(value: '${e['id']}',
              child: Text('${e['name'] ?? e['name_en'] ?? e['id']}', overflow: TextOverflow.ellipsis))).toList(),
            validator: (v) => v == null ? 'Select $label' : null,
            onChanged: saving || options.isEmpty ? null : onChanged,
          ));
        }
        return AlertDialog(title: Text(item == null ? 'Add property' : 'Edit property'),
          content: SizedBox(width: 430, child: SingleChildScrollView(child: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
            field('Property name', name),
            select('Property type', typeId, types, (v) => update(() => typeId = v)),
            select('Region', regionId, regions, (v) async {
              update(() { regionId = v; districtId = null; wardId = null; districts = []; wards = []; });
              if (v != null) {
                try { final data = rows(await api.request('GET', ['locations', 'districts', v])); if (ctx.mounted && regionId == v) update(() => districts = data); }
                catch (e) { notify('Unable to load districts: $e'); }
              }
            }),
            select('District', districtId, districts, (v) async {
              update(() { districtId = v; wardId = null; wards = []; });
              if (v != null) {
                try { final data = rows(await api.request('GET', ['locations', 'wards', v])); if (ctx.mounted && districtId == v) update(() => wards = data); }
                catch (e) { notify('Unable to load wards: $e'); }
              }
            }),
            select('Ward', wardId, wards, (v) => update(() => wardId = v)),
            field('Street', street), field('Description', description, required: false),
          ])))),
          actions: [TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: saving ? null : () async {
              if (!formKey.currentState!.validate()) return;
              update(() => saving = true);
              try {
                await api.request(item == null ? 'POST' : 'PUT', item == null ? ['properties'] : ['properties', '${item['id']}'], body: {
                  'name': name.text.trim(), 'property_type_id': int.parse(typeId!),
                  'region_id': int.parse(regionId!), 'district_id': int.parse(districtId!),
                  'ward_id': int.parse(wardId!), 'street': street.text.trim(), 'description': description.text.trim(),
                });
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                notify(item == null ? 'Property created' : 'Property updated');
                refresh();
              } catch (e) { notify(e.toString()); if (ctx.mounted) update(() => saving = false); }
            }, child: Text(saving ? 'Saving…' : 'Save'))],
        );
      }));
    } finally {
      for (final controller in [name, street, description]) { controller.dispose(); }
    }
    } catch (e) { notify('Unable to open property form: $e'); }
  }

  Future<void> remove(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete property?'), content: Text('Delete ${item['name']}? This action may be blocked when linked units exist.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))]));
    if (confirmed != true) return;
    try {
      await api.request('DELETE', ['properties', '${item['id']}']);
      notify('Property deleted');
      refresh();
    } catch (e) { notify(e.toString()); }
  }

  String typeFilter = '', regionFilter = '', sortBy = 'default';

  @override
  Widget build(BuildContext context) {
    final types = mwOptions(items, 'property_type_name');
    final regions = mwOptions(items, 'region_name');
    final activeType = types.contains(typeFilter) ? typeFilter : '';
    final activeRegion = regions.contains(regionFilter) ? regionFilter : '';
    final filtered = items.where((p) =>
      (activeType.isEmpty || p['property_type_name'] == activeType) &&
      (activeRegion.isEmpty || p['region_name'] == activeRegion) &&
      [p['name'], p['region_name'], p['district_name'], p['street'], p['property_type_name']]
        .any((v) => (v ?? '').toString().toLowerCase().contains(search.toLowerCase()))).toList();
    if (sortBy == 'name') filtered.sort((a,b) => mwValue(a['name']).toLowerCase().compareTo(mwValue(b['name']).toLowerCase()));
    if (sortBy == 'units') filtered.sort((a,b) => (num.tryParse(mwValue(b['units_count'])) ?? 0).compareTo(num.tryParse(mwValue(a['units_count'])) ?? 0));
    return MwPage(onRefresh: refresh, children: [
      MwSectionHeader(title: 'Properties', subtitle: 'Manage your buildings and rental portfolio.', actionLabel: 'Add property', onAction: loading ? null : () => edit(), onRefresh: refresh),
      MwSearch(hint: 'Search name or location', onChange: (s) => setState(() => search = s)),
      MwFilterPanel(active: (activeType.isNotEmpty ? 1 : 0) + (activeRegion.isNotEmpty ? 1 : 0) + (sortBy != 'default' ? 1 : 0), onReset: () => setState(() { typeFilter = ''; regionFilter = ''; sortBy = 'default'; }), filters: [
        if (types.isNotEmpty) MwFilterChips(options: {'':'All types', for (final t in types) t:t}, selected: activeType, onChange: (v) => setState(() => typeFilter = v)),
        if (regions.isNotEmpty) MwSelect(label: 'Region', value: activeRegion, options: {'':'All regions', for (final r in regions) r:r}, onChange: (v) => setState(() => regionFilter = v)),
        MwSelect(label: 'Sort by', value: sortBy, options: const {'default':'Default order','name':'Name A–Z','units':'Most units'}, onChange: (v) => setState(() => sortBy = v)),
      ]),
      if (loading || error != null) MwLoadState(loading: loading, error: error, retry: refresh)
      else MwCollection(compactGrid: true, emptyMessage: 'No properties found', columns: const ['Type','Location','Units'], records: [
        for (final p in filtered) MwRecord(title: mwValue(p['name']), subtitle: mwJoin([p['region_name'],p['district_name'],p['ward_name'],p['street']]),
          icon: Icons.home_work_outlined, status: (p['status'] ?? '').toString(),
          fields: {'Type':mwValue(p['property_type_name']), 'Location':mwValue(mwJoin([p['region_name'], p['district_name'], p['ward_name'], p['street']])), 'Units':mwValue(p['units_count'])},
          actions: [MwAction('View', Icons.visibility_outlined, () => details(p)), MwAction('Edit', Icons.edit_outlined, () => edit(p)),
            if (widget.onOpenUnits != null) MwAction('View units', Icons.apartment_rounded, () => widget.onOpenUnits!(p['id'].toString())),
            if (widget.onAddUnit != null) MwAction('Add unit', Icons.add, () => widget.onAddUnit!(p['id'].toString())),
            MwAction('Delete', Icons.delete_outline, () => remove(p))]),
      ]),
    ]);
  }

}
