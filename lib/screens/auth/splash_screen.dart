import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
      });

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    _scaleAnimation = Tween<double>(
      begin: 0.75,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF071426);
    const gold = Color(0xFFD6B36A);
    const white = Colors.white;

    return Scaffold(
      backgroundColor: navy,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: const Color(0xFF102743),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: gold, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      size: 52,
                      color: gold,
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text(
                    'NOVARA',
                    style: TextStyle(
                      color: white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 5,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'BANK',
                    style: TextStyle(
                      color: gold,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 8,
                    ),
                  ),

                  const SizedBox(height: 18),

                  Container(width: 55, height: 2, color: gold),

                  const SizedBox(height: 18),

                  const Text(
                    'Banking Without Boundaries',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFD7DEE8),
                      fontSize: 14,
                      letterSpacing: 0.8,
                    ),
                  ),

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
