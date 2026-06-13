import 'dart:async';

import 'package:flutter/material.dart';
import 'screens/scan_page.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C61FF),
          secondary: Color(0xFFBFA8FF),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Debug log to verify splash executes
    // ignore: avoid_print
    print('SplashScreen: initState');
    // Show splash for a short time, then navigate to ScanPage
    Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      // ignore: avoid_print
      print('SplashScreen: navigating to ScanPage');
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const ScanPage()));
    });
  }

  @override
  Widget build(BuildContext context) {
    // ignore: avoid_print
    print('SplashScreen: build');
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'ID SCAN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    shadows: [
                      Shadow(
                        color: Colors.black.withOpacity(0.4),
                        offset: const Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 120,
                child: LinearProgressIndicator(
                  color: Colors.white.withOpacity(0.9),
                  backgroundColor: Colors.white.withOpacity(0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
