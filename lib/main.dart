import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_options.dart'; // File hasil generate dari flutterfire configure
import 'screens/auth_role_gate.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/app_scroll_behavior.dart';

void main() async {
  // Wajib dipanggil sebelum Firebase.initializeApp
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase dengan proteksi error
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await Supabase.initialize(
      url: 'https://ddyccqzcacoblggriibr.supabase.co',
      publishableKey: 'sb_publishable__o8XtvRRX4FN2rlAm_VzrQ_H0E8b8LK',
    );
    debugPrint("Firebase initialized successfully");
  } catch (e, stack) {
    debugPrint("Firebase init error: $e");
    debugPrint("$stack");
  }

  runApp(const DragRacingApp());
}

class DragRacingApp extends StatelessWidget {
  const DragRacingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drag Hub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scrollBehavior: const DragHubScrollBehavior(),
      home: const SplashScreen(next: AuthRoleGate()),
    );
  }
}
