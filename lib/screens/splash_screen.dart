import 'package:flutter/material.dart';

import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) {
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffFDF3F6),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ==================================================
                // BUILDING LOGO
                // ==================================================
                Image.asset(
                  'assets/images/grand_palace_logo.png',
                  width: 300,
                  height: 170,
                  fit: BoxFit.contain,
                ),

                const SizedBox(height: 28),

                // ==================================================
                // GUEST HOUSE NAME
                // ==================================================
                const Text(
                  'The Grand Palace',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w600,
                    color: Color(0xffB83F68),
                    letterSpacing: 0.4,
                  ),
                ),

                const SizedBox(height: 4),

                const Text(
                  'Guest House',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: Color(0xff777174),
                    letterSpacing: 1.5,
                  ),
                ),

                const SizedBox(height: 48),

                // ==================================================
                // MANAGEMENT NAME
                // ==================================================
                const Text(
                  'The Grand Palace Management',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Color(0xff9A9499),
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
