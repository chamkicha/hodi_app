import 'package:flutter/material.dart';
const mwGreen = Color(0xFF12584A);
const mwInk = Color(0xFF182D28);
const mwMuted = Color(0xFF65756F);
const mwCanvas = Color(0xFFF5F7F4);
const mwMint = Color(0xFFE5F1EB);
const mwLine = Color(0xFFDFE7E1);
ThemeData mwenyenyumbaTheme(BuildContext context) {
  final base = ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: mwGreen).copyWith(primary: mwGreen, onPrimary: Colors.white, surface: Colors.white, onSurface: mwInk, secondaryContainer: mwMint, onSecondaryContainer: mwGreen));
  return base.copyWith(scaffoldBackgroundColor: mwCanvas,
    textTheme: base.textTheme.apply(bodyColor: mwInk, displayColor: mwInk).copyWith(
      headlineSmall: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: mwInk, letterSpacing: -.7),
      titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: mwInk),
      titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: mwInk),
      bodyMedium: const TextStyle(fontSize: 14, color: mwInk, height: 1.35),
      bodySmall: const TextStyle(fontSize: 12, color: mwMuted, height: 1.35)),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: mwInk, elevation: 0, surfaceTintColor: Colors.transparent),
    inputDecorationTheme: InputDecorationThemeData(filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: mwLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: mwLine))),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: mwGreen, foregroundColor: Colors.white),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: mwMint, height: 70, labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 10, fontWeight: FontWeight.w600))));
}
String mwValue(dynamic value) => value == null || value.toString().trim().isEmpty ? '—' : value.toString();
String mwTitle(String text) => text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
String mwJoin(Iterable<dynamic> values) => values.where((v) => v != null && v.toString().trim().isNotEmpty).join(' · ');
List<String> mwOptions(Iterable<Map<String, dynamic>> records, String key) =>
    records.map((r) => (r[key] ?? '').toString()).where((v) => v.isNotEmpty).toSet().toList()..sort();
class MwPanel extends StatelessWidget {
  const MwPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(padding: padding,
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: mwLine), borderRadius: BorderRadius.circular(18)), child: child);
}
class MwSectionHeader extends StatelessWidget {
  const MwSectionHeader({super.key, required this.title, required this.subtitle, this.actionLabel, this.onAction, this.onRefresh});
  final String title, subtitle;
  final String? actionLabel;
  final VoidCallback? onAction, onRefresh;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineSmall)),
      if (onRefresh != null) IconButton(onPressed: onRefresh, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded, color: mwGreen))]),
    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    if (actionLabel != null) ...[const SizedBox(height: 12), FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add_rounded), label: Text(actionLabel!))],
  ]);
}
class MwSearch extends StatelessWidget {
  const MwSearch({super.key, required this.hint, required this.onChange, this.onSubmit, this.onSearch});
  final String hint;
  final ValueChanged<String> onChange;
  final ValueChanged<String>? onSubmit;
  final VoidCallback? onSearch;
  @override
  Widget build(BuildContext context) => TextField(onChanged: onChange, onSubmitted: onSubmit, textInputAction: TextInputAction.search,
    decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search_rounded, color: mwMuted),
      suffixIcon: onSearch == null ? null : IconButton(onPressed: onSearch, icon: const Icon(Icons.arrow_forward_rounded), tooltip: 'Search')));
}
class MwFilterChips extends StatelessWidget {
  const MwFilterChips({super.key, required this.options, required this.selected, required this.onChange});
  final Map<String, String> options;
  final String selected;
  final ValueChanged<String> onChange;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 7, runSpacing: 4, children: [
    for (final e in options.entries) ChoiceChip(label: Text(e.value), selected: e.key == selected,
      onSelected: (_) => onChange(e.key), showCheckmark: false, selectedColor: mwGreen, backgroundColor: Colors.white,
      labelStyle: TextStyle(color: e.key == selected ? Colors.white : mwInk, fontWeight: FontWeight.w600),
      side: const BorderSide(color: mwLine), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
  ]);
}
class MwSelect extends StatelessWidget {
  const MwSelect({super.key, required this.label, required this.value, required this.options, required this.onChange});
  final String label, value;
  final Map<String,String> options;
  final ValueChanged<String> onChange;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(key: ValueKey('$label:$value'), initialValue: options.containsKey(value) ? value : null,
    isExpanded: true, decoration: InputDecoration(labelText: label),
    items: [for (final item in options.entries) DropdownMenuItem(value: item.key, child: Text(item.value, overflow: TextOverflow.ellipsis))],
    onChanged: (v) { if (v != null) onChange(v); });
}
/// Compact expandable filter panel: results and search remain visible.
class MwFilterPanel extends StatelessWidget {
  const MwFilterPanel({super.key, required this.filters, required this.onReset, this.active = 0});
  final List<Widget> filters;
  final VoidCallback onReset;
  final int active;
  @override
  Widget build(BuildContext context) => MwPanel(padding: EdgeInsets.zero,
    child: ExpansionTile(
      key: const PageStorageKey('mw-filter-panel'),
      shape: const Border(), collapsedShape: const Border(),
      leading: const Icon(Icons.tune_rounded, color: mwGreen),
      title: const Text('Filters & sort', style: TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(active == 0 ? 'All records' : '$active active', style: const TextStyle(color: mwMuted, fontSize: 12)),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final filter in filters) Padding(padding: const EdgeInsets.only(bottom: 10), child: filter),
        Align(alignment: Alignment.centerRight, child: TextButton(onPressed: onReset, child: const Text('Reset filters'))),
      ],
    ));
}

class MwAction {
  const MwAction(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;
}
class MwRecord {
  const MwRecord({required this.title, required this.subtitle, required this.icon, this.status = '', required this.fields, required this.actions});
  final String title, subtitle, status;
  final IconData icon;
  final Map<String, String> fields;
  final List<MwAction> actions;
}
class MwStatus extends StatelessWidget {
  const MwStatus(this.value, {super.key});
  final String value;
  @override
  Widget build(BuildContext context) {
    final v = value.toLowerCase();
    final good = ['active','occupied','paid','completed','success','successful'].contains(v);
    final warning = ['vacant','pending','partial','maintenance','unpaid'].contains(v);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: good ? mwMint : warning ? const Color(0xFFFFF1D7) : const Color(0xFFF0F2F1), borderRadius: BorderRadius.circular(20)),
      child: Text(mwTitle(value), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: good ? mwGreen : warning ? const Color(0xFF825519) : mwMuted)));
  }
}
class MwCollection extends StatefulWidget {
  const MwCollection({super.key, required this.records, required this.columns, required this.emptyMessage, this.compactGrid = false});
  final List<MwRecord> records;
  final List<String> columns;
  final String emptyMessage;
  final bool compactGrid;
  @override
  State<MwCollection> createState() => _MwCollectionState();
}
class _MwCollectionState extends State<MwCollection> {
  bool? table;
  Widget menu(MwRecord r) => PopupMenuButton<int>(tooltip: 'Actions for ${r.title}',
    onSelected: (i) => r.actions[i].onTap(),
    itemBuilder: (_) => [for (int i = 0; i < r.actions.length; i++)
      PopupMenuItem(value: i, child: Row(children: [Icon(r.actions[i].icon, size: 18), const SizedBox(width: 10), Flexible(child: Text(r.actions[i].label))]))]);
  Widget card(MwRecord r) => MwPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 46, height: 46, decoration: BoxDecoration(color: mwMint, borderRadius: BorderRadius.circular(13)), child: Icon(r.icon, color: mwGreen)),
      const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        if (r.subtitle.isNotEmpty) Text(r.subtitle, style: const TextStyle(color: mwMuted, fontSize: 12)),
      ])), if (r.actions.isNotEmpty) menu(r)]),
    if (r.status.isNotEmpty) ...[const SizedBox(height: 10), MwStatus(r.status)],
    if (r.fields.isNotEmpty) ...[const SizedBox(height: 12), const Divider(height: 1, color: mwLine), const SizedBox(height: 12),
      Wrap(spacing: 20, runSpacing: 10, children: [for (final field in r.fields.entries)
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(field.key, style: const TextStyle(fontSize: 11, color: mwMuted)), Text(field.value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ])])],
    if (r.actions.isNotEmpty) ...[const SizedBox(height: 12), OutlinedButton.icon(onPressed: r.actions.first.onTap, icon: Icon(r.actions.first.icon, size: 17), label: Text(r.actions.first.label))],
  ]));
  Widget compactCard(MwRecord r) => MwPanel(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: mwMint, borderRadius: BorderRadius.circular(12)), child: Icon(r.icon, color: mwGreen, size: 21)),
      const Spacer(), if (r.actions.isNotEmpty) menu(r),
    ]),
    const SizedBox(height: 8),
    Text(r.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
    if (r.subtitle.isNotEmpty) ...[const SizedBox(height: 4), Text(r.subtitle, style: const TextStyle(fontSize: 11, color: mwMuted))],
    if (r.status.isNotEmpty) ...[const SizedBox(height: 8), MwStatus(r.status)],
    const SizedBox(height: 10), const Divider(height: 1, color: mwLine), const SizedBox(height: 10),
    for (final field in r.fields.entries)
      if (field.key != 'Location') Padding(padding: const EdgeInsets.only(bottom: 6), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(field.key, style: const TextStyle(fontSize: 11, color: mwMuted)),
          Text(field.value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      )),
    if (r.actions.isNotEmpty) SizedBox(width: double.infinity, child: OutlinedButton(
      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8)),
      onPressed: r.actions.first.onTap, child: Text(r.actions.first.label, textAlign: TextAlign.center))),
  ]));
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
    final useTable = table ?? c.maxWidth >= 820;
    final count = c.maxWidth >= 1050 ? 3 : c.maxWidth >= 600 || (widget.compactGrid && c.maxWidth >= 330 && MediaQuery.textScalerOf(context).scale(14) <= 20) ? 2 : 1;
    final width = (c.maxWidth - (count - 1) * 12) / count;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(widget.records.length.toString() + (widget.records.length == 1 ? ' record' : ' records'), style: const TextStyle(color: mwMuted, fontWeight: FontWeight.w600))),
        IconButton(tooltip: 'Cards', isSelected: !useTable, selectedIcon: const Icon(Icons.grid_view_rounded, color: mwGreen), icon: const Icon(Icons.grid_view_outlined), onPressed: () => setState(() => table = false)),
        IconButton(tooltip: 'Table', isSelected: useTable, selectedIcon: const Icon(Icons.table_rows_rounded, color: mwGreen), icon: const Icon(Icons.table_rows_outlined), onPressed: () => setState(() => table = true)),
      ]),
      if (widget.records.isEmpty) MwPanel(child: Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 30), child: Column(children: [const Icon(Icons.inbox_outlined, color: mwMuted, size: 34), const SizedBox(height: 8), Text(widget.emptyMessage, textAlign: TextAlign.center)]))))
      else if (useTable) MwPanel(padding: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.fromLTRB(12, 10, 12, 0), child: Text('Scroll horizontally to see all columns', style: TextStyle(fontSize: 11, color: mwMuted))),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(headingRowColor: const WidgetStatePropertyAll(mwMint), columnSpacing: 20, dataRowMinHeight: 54, dataRowMaxHeight: 86,
          columns: [const DataColumn(label: Text('Name / reference')), const DataColumn(label: Text('Status')), for (final col in widget.columns) DataColumn(label: Text(col)), const DataColumn(label: Text('Actions'))],
          rows: [for (final r in widget.records) DataRow(cells: [
            DataCell(SizedBox(width: 170, child: Text(r.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)))),
            DataCell(r.status.isEmpty ? const Text('—') : MwStatus(r.status)),
            for (final col in widget.columns) DataCell(ConstrainedBox(constraints: const BoxConstraints(maxWidth: 220), child: Text(r.fields[col] ?? '—', maxLines: 2, overflow: TextOverflow.ellipsis))),
            DataCell(r.actions.isEmpty ? const SizedBox.shrink() : menu(r)),
          ])])),
      ]))
      else Wrap(spacing: 12, runSpacing: 12, children: [for (final r in widget.records) SizedBox(width: width, child: width < 245 ? compactCard(r) : card(r))]),
    ]);
  });
}
class MwPage extends StatelessWidget {
  const MwPage({super.key, required this.onRefresh, required this.children});
  final Future<void> Function() onRefresh;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => RefreshIndicator(onRefresh: onRefresh, child: ListView(physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24), children: [for (final child in children) Padding(padding: const EdgeInsets.only(bottom: 12), child: child)]));
}
class MwLoadState extends StatelessWidget {
  const MwLoadState({super.key, required this.loading, required this.error, required this.retry});
  final bool loading;
  final String? error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => MwPanel(child: Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Center(child: loading ? const CircularProgressIndicator() : Column(children: [
      const Icon(Icons.error_outline, color: mwMuted), const SizedBox(height: 8), Text(error ?? '', textAlign: TextAlign.center), TextButton(onPressed: retry, child: const Text('Retry')),
  ]))));
}
