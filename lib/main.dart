import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:turbidity_app/screens/home_screen.dart';
import 'package:turbidity_app/screens/notification_screen.dart';
import 'package:turbidity_app/screens/reports_Screen.dart';
import 'package:turbidity_app/screens/turbidity_screen.dart';
import 'package:turbidity_app/screens/settings_screen.dart';
import 'package:turbidity_app/services/turbidity_alert_service.dart';
import 'firebase_options.dart';
import 'screens/splach_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  TurbidityAlertService.startListening();
  runApp(const AquateqApp());
}

class AquateqApp extends StatelessWidget {
  const AquateqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AQUATEC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        //'/turbidity': (context) => const TurbidityScreen(),
        '/reports': (context) => const ReportsScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/notifications': (context) => const NotificationScreen(),
      },
    );
  }
}
