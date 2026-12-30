import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../landing.dart';

/// Local navigation gate only. Protected API requests must still be authorized
/// by the backend; a stored token does not prove workspace membership.
class MwenyenyumbaAccessGate extends StatelessWidget {
  final Widget Function() builder;

  const MwenyenyumbaAccessGate({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final hasSession = context.watch<AuthProvider>().isAuthenticated;
    return hasSession ? builder() : const HodiLandingPage();
  }
}
