import '../../core/components/app_notification.dart';
import 'widgets/mwenyenyumba_design.dart';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import 'services/mwenyenyumba_api_client.dart';
import 'services/mwenyenyumba_access_service.dart';

class DashboardView extends StatefulWidget {
  final ValueChanged<int>? onNavigate;
  const DashboardView({super.key, this.onNavigate});
  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  String period = 'year';
  Map<String, dynamic>? data;
  String? error;
  bool loading = true;
  bool exporting = false;
  int generation = 0;
  String? token;
  final money = NumberFormat('#,##0.##');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = context.watch<AuthProvider>().token;
    if (generation == 0 || current != token) {
      token = current;
      data = null;
      load();
    }
  }

  Future<void> load() async {
    final id = ++generation;
    final client = MwenyenyumbaApiClient(context.read<AuthProvider>());
    setState(() { loading = true; error = null; });
    try {
      final result = await client.request('GET', ['v1', 'dashboard'], query: {'period': period});
      if (result is! Map || result['success'] != true) throw const FormatException();
      for (final key in ['totalExpected','totalPaid','outstanding','totalProperties','totalUnits','occupiedUnits','vacantUnits','activeTenants','activeLeases','expiringLeases','occupancyRate']) {
        if (result[key] is! num) throw const FormatException();
      }
      if (!mounted || id != generation) return;
      setState(() { data = Map<String,dynamic>.from(result); loading = false; });
    } catch (e) {
      if (!mounted || id != generation) return;
      setState(() { loading = false; data = null; error = e is MwenyenyumbaAccessException ? e.message : 'Unable to load dashboard. Please retry.'; });
    }
  }

  Future<void> exportReport(String format) async {
    final auth = context.read<AuthProvider>();
    final session = auth.token;
    final selectedPeriod = period;
    final id = generation;
    final render = context.findRenderObject();
    final origin = render is RenderBox && render.hasSize
        ? render.localToGlobal(Offset.zero) & render.size
        : const Rect.fromLTWH(0, 0, 1, 1);
    setState(() => exporting = true);
    try {
      final result = await MwenyenyumbaApiClient(auth).request('GET', ['v1', 'dashboard', 'export'], query: {'period': selectedPeriod, 'format': format});
      if (!mounted || auth.token != session || generation != id) return;
      if (result is! Map || result['success'] != true || result['content'] is! String || result['filename'] is! String) throw const FormatException();
      final bytes = base64Decode(result['content'] as String);
      final name = result['filename'] as String;
      if (format == 'pdf') {
        await Printing.sharePdf(bytes: bytes, filename: name);
      } else {
        await SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', name: name)], fileNameOverrides: [name], sharePositionOrigin: origin));
      }
    } catch (_) {
      if (mounted && auth.token == session) AppNotification.of(context).showSnackBar(const SnackBar(content: Text('Unable to export report. Please retry.')));
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Widget tile(String label, String value, [IconData icon = Icons.insights_outlined]) => MwPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 40, height: 40, decoration: BoxDecoration(color: mwMint, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: mwGreen, size: 22)),
    const SizedBox(height: 10), Text(label, style: const TextStyle(color: mwMuted, fontSize: 12)),
    const SizedBox(height: 6), Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: mwInk)),
  ]));
  Widget grid(List<Widget> items) => LayoutBuilder(builder: (_, c) {
    final n = c.maxWidth >= 900 ? 4 : c.maxWidth >= 560 ? 3 : c.maxWidth >= 280 ? 2 : 1;
    final w = (c.maxWidth - (n - 1) * 10) / n;
    return Wrap(spacing: 10, runSpacing: 10, children: [for (final item in items) SizedBox(width: w, child: item)]);
  });
  num amountOf(dynamic value) => value is num ? value : num.tryParse('$value') ?? 0;

  Widget report(String title, dynamic raw, String Function(Map) label, {bool bars = false}) {
    final rows = raw is List ? raw.whereType<Map>().toList() : <Map>[];
    final max = rows.fold<num>(1, (v, r) => amountOf(r['amount']) > v ? amountOf(r['amount']) : v);
    return MwPanel(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        if (rows.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No records')),
        for (final r in rows) ...[
          const SizedBox(height: 12),
          Row(children: [Expanded(child: Text(label(r))), const SizedBox(width: 8), Flexible(child: Text('TZS ${money.format(amountOf(r['amount']))}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600)))]),
          if (bars) Padding(padding: const EdgeInsets.only(top: 5), child: LinearProgressIndicator(value: (amountOf(r['amount']) / max).clamp(0.0, 1.0).toDouble())),
        ],
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    return MwPage(onRefresh: load, children: [
      MwSectionHeader(title: 'Overview', subtitle: 'Your rental portfolio at a glance.', onRefresh: loading ? null : load),
      if (widget.onNavigate != null) MwPanel(padding: const EdgeInsets.all(10), child:
        LayoutBuilder(builder: (context, constraints) {
          const items = [(1, Icons.home_work_outlined, 'Properties'), (2, Icons.apartment_rounded, 'Units'),
            (3, Icons.people_outline, 'Tenants'), (4, Icons.description_outlined, 'Leases'),
            (5, Icons.payments_outlined, 'Payments')];
          final columns = constraints.maxWidth >= 480 ? 5 : 3;
          final width = (constraints.maxWidth - (columns - 1) * 5) / columns;
          return Wrap(spacing: 5, runSpacing: 5, children: [
            for (final item in items) SizedBox(width: width, child: TextButton(
              onPressed: () => widget.onNavigate!(item.$1),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8)),
              child: Column(children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(color: mwMint, borderRadius: BorderRadius.circular(14)), child: Icon(item.$2, color: mwGreen)),
                const SizedBox(height: 6), Text(item.$3, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              ]),
            )),
          ]);
        })),
      MwFilterChips(options: const {'month':'This month','year':'This year','3years':'3 years','all':'All time'}, selected: period, onChange: (v) { if (period != v) { setState(() { period = v; data = null; }); load(); } }),
      if (loading || exporting) const LinearProgressIndicator(),
      if (d != null && d.containsKey('cashCollected')) Wrap(spacing: 8, children: [
        OutlinedButton.icon(onPressed: loading || exporting ? null : () => exportReport('pdf'), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Export PDF')),
        OutlinedButton.icon(onPressed: loading || exporting ? null : () => exportReport('xlsx'), icon: const Icon(Icons.table_chart_outlined), label: const Text('Export Excel')),
      ]),
      if (error != null) ...[const SizedBox(height: 24), Text(error!), TextButton(onPressed: load, child: const Text('Retry'))],
      if (d == null && loading) ...List.generate(4, (_) => const Card(child: SizedBox(height: 75))),
      if (d != null) ...[
        Card(color: mwGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Expected contract rent', style: TextStyle(color: Colors.white70)), Text('TZS ${money.format(d['totalExpected'])}', style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.bold)), const Text('Whole contracts overlapping selected period', style: TextStyle(color: Colors.white70))]))),
        grid([
          tile('Collected (selected contracts)', 'TZS ${money.format(d['totalPaid'])}', Icons.payments_outlined),
          tile('Outstanding (selected contracts)', 'TZS ${money.format(d['outstanding'])}', Icons.account_balance_wallet_outlined),
          tile('Properties', d['totalProperties'].toString(), Icons.home_work_outlined),
          tile('Units', d['totalUnits'].toString(), Icons.apartment_rounded),
          tile('Occupied', d['occupiedUnits'].toString(), Icons.check_circle_outline),
          tile('Vacant', d['vacantUnits'].toString(), Icons.meeting_room_outlined),
          tile('Active tenants', d['activeTenants'].toString(), Icons.people_outline),
          tile('Active leases', d['activeLeases'].toString(), Icons.description_outlined),
        ]),
        MwPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Occupancy: ${d['occupancyRate']}%', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: ((d['occupancyRate'] as num)/100).clamp(0.0,1.0).toDouble(), borderRadius: BorderRadius.circular(12), minHeight: 9),
        ])),
        tile('Leases expiring in 30 days', '${d['expiringLeases']}'),
        if (d.containsKey('cashCollected')) ...[
          tile('Recorded collections in period', 'TZS ${money.format(amountOf(d['cashCollected']))}'),
          report('Monthly collections', d['monthlyCollections'], (r) => "${r['year']}-${r['month'].toString().padLeft(2, '0')}", bars: true),
          report('Property collections', d['propertyPerformance'], (r) => '${r['name']}', bars: true),
          report('Outstanding contracts', d['outstandingLeases'], (r) => '${r['lease_no']}'),
          report('Recent payments', d['recentPayments'], (r) => "${r['payment_ref_no']} · ${r['payment_date']}"),
        ],

        if (d['totalProperties'] == 0) const Text('No properties recorded yet.'),
        const SizedBox(height: 12), const Text('Recently added leases', style: TextStyle(fontWeight: FontWeight.bold)),
        if (d['recentLeases'] is List && (d['recentLeases'] as List).isEmpty) const Text('No leases recorded.'),
        if (d['recentLeases'] is List) for (final item in d['recentLeases'] as List) if (item is Map) ListTile(title: Text('${item['lease_no'] ?? item['id']}'), subtitle: Text('${item['created_at'] ?? ''}')),
      ],
    ]);
  }
}
