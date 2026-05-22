import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/super_app_landing_view.dart';
import 'providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authProvider = AuthProvider();
  await authProvider.loadToken();
  await authProvider.loadActiveEvent(); // 🔥 ADD THIS

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HODI',
      theme: ThemeData(
        primarySwatch: Colors.red,
      ),
      home: const SuperAppLandingView(),
    );
  }
}