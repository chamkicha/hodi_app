import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../login/login_view.dart';
import 'property_module.dart';
import 'widgets/mwenyenyumba_design.dart';

class HodiLandingPage extends StatefulWidget {
  const HodiLandingPage({super.key});
  @override
  State<HodiLandingPage> createState() => _HodiLandingPageState();
}
class _HodiLandingPageState extends State<HodiLandingPage> {
  bool _sw = false;
  String tr(String en, String sw) => _sw ? sw : en;
  Future<void> _openLogin() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(builder: (_) => const LoginView()));
    }
    if (!mounted || !auth.isAuthenticated) return;
    await Navigator.of(context).pushReplacement<void, void>(MaterialPageRoute<void>(builder: (_) => const HodiPropertyModule()));
  }
  Future<void> _openGuest() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(builder: (_) => const GuestOtpLoginView()));
    }
    if (!mounted || !auth.isAuthenticated) return;
    await Navigator.of(context).pushReplacement<void, void>(MaterialPageRoute<void>(builder: (_) => const HodiPropertyModule()));
  }
  @override
  Widget build(BuildContext context) => Theme(data: mwenyenyumbaTheme(context), child: Scaffold(
    body: SafeArea(child: LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 760;
      final hero = ClipRRect(borderRadius: BorderRadius.circular(24), child: Stack(children: [
        Positioned.fill(child: Image.asset('assets/images/hodimwenyenyumba.png', fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const ColoredBox(color: mwGreen, child: Center(child: Icon(Icons.home_work_outlined, color: Colors.white54, size: 80))))),
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, mwInk.withValues(alpha: .96)], stops: const [.25, 1])))),
        Padding(padding: EdgeInsets.fromLTRB(20, wide ? 330 : 160, 20, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('Your properties.\nUnder control.', 'Mali zako.\nZinadhibitiwa.'), style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.w800, height: 1.08, letterSpacing: -.8)),
            const SizedBox(height: 9),
            Text(tr('A simpler way to manage rental properties.', 'Njia rahisi ya kusimamia nyumba za kupangisha.'), style: const TextStyle(color: Colors.white70, fontSize: 14)),
          ])),
      ]));
      final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Manage with confidence', 'Simamia kwa uhakika'), style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 7),
        Text(tr('Track rent, organize tenants and manage your leases from one place.', 'Fuatilia kodi, wapangaji na mikataba sehemu moja.'), style: const TextStyle(color: mwMuted)),
        const SizedBox(height: 16),
        for (final item in [(Icons.home_work_outlined, tr('Properties & units','Nyumba na vyumba')), (Icons.people_outline, tr('Tenants & leases','Wapangaji na mikataba')), (Icons.payments_outlined, tr('Rent & payments','Kodi na malipo'))])
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
            Container(width: 38, height: 38, decoration: BoxDecoration(color: mwMint, borderRadius: BorderRadius.circular(12)), child: Icon(item.$1, size: 20, color: mwGreen)),
            const SizedBox(width: 12), Expanded(child: Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w600))),
          ])),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton(key: const Key('mwenyenyumba-entry-login'), onPressed: _openLogin,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)), child: Text(tr('Login','Ingia')))),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: OutlinedButton(key: const Key('mwenyenyumba-entry-guest'), onPressed: _openGuest,
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)), child: Text(tr('Continue as guest','Endelea kama mgeni')))),
      ]);
      return SingleChildScrollView(padding: const EdgeInsets.all(18), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1040), child: Column(children: [
        Row(children: [
          IconButton(tooltip: 'Back to HODI', onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded)),
          const SizedBox(width: 5), const Expanded(child: Text('HODI MWENYENYUMBA', style: TextStyle(color: mwGreen, fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: .3))),
          TextButton(onPressed: () => setState(() => _sw = !_sw), child: Text(_sw ? 'SW / EN' : 'EN / SW')),
        ]),
        const SizedBox(height: 12),
        if (wide) Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: hero), const SizedBox(width: 28), Expanded(child: content)])
        else Column(crossAxisAlignment: CrossAxisAlignment.start, children: [hero, const SizedBox(height: 20), content]),
      ]))));
    })),
  ));
}
