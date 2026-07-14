import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _taglineController;
  late AnimationController _shieldController;
  late AnimationController _countdownController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _taglineOpacity;
  late Animation<Offset> _taglineSlide;
  late Animation<double> _shieldRotation;
  late Animation<double> _shieldScale;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _taglineController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _shieldController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));
    _countdownController = AnimationController(vsync: this, duration: const Duration(seconds: 5));

    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _logoController, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.5)));

    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _taglineController, curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(CurvedAnimation(parent: _taglineController, curve: Curves.easeOutCubic));

    _shieldRotation = Tween<double>(begin: -0.1, end: 0.0).animate(CurvedAnimation(parent: _shieldController, curve: Curves.easeOutCubic));
    _shieldScale = Tween<double>(begin: 0.8, end: 1.0).animate(CurvedAnimation(parent: _shieldController, curve: Curves.easeOutCubic));

    _startAnimations();
    _countdownController.addStatusListener((status) {
      if (status == AnimationStatus.completed) _navigate();
    });
    _countdownController.forward();
  }

  void _startAnimations() async {
    _shieldController.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    _taglineController.forward();
  }

  void _navigate() {
    if (!mounted) return;
    context.go('/onboarding');
  }

  @override
  void dispose() {
    _countdownController.dispose();
    _logoController.dispose();
    _taglineController.dispose();
    _shieldController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [VaultColors.backgroundDark, VaultColors.primaryDarker, VaultColors.backgroundDark],
          ),
        ),
        child: Column(
          children: [
            const Spacer(flex: 3),
            AnimatedBuilder(
              animation: _shieldController,
              builder: (_, _) => Transform.rotate(
                angle: _shieldRotation.value,
                child: Transform.scale(
                  scale: _shieldScale.value,
                  child: AnimatedBuilder(
                    animation: _logoController,
                    builder: (_, _) => Transform.scale(
                      scale: _logoScale.value,
                      child: Opacity(
                        opacity: _logoOpacity.value,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [VaultColors.primary, VaultColors.accent]),
                            boxShadow: [BoxShadow(color: VaultColors.accent.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 5)],
                          ),
                          child: const Icon(Icons.shield_rounded, size: 48, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            AnimatedBuilder(
              animation: _logoController,
              builder: (_, _) => Opacity(
                opacity: _logoOpacity.value,
                child: Text('VAULT', style: GoogleFonts.playfairDisplay(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 6)),
              ),
            ),
            const SizedBox(height: 12),
            SlideTransition(
              position: _taglineSlide,
              child: FadeTransition(
                opacity: _taglineOpacity,
                child: Text('Secure Steganography Platform', style: GoogleFonts.inter(fontSize: 14, color: VaultColors.textSecondary, letterSpacing: 2, fontWeight: FontWeight.w300)),
              ),
            ),
            const Spacer(flex: 3),
            _buildCountdown(),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdown() {
    return FadeTransition(
      opacity: _taglineOpacity,
      child: AnimatedBuilder(
        animation: _countdownController,
        builder: (_, _) {
          final progress = _countdownController.value;
          final secondsLeft = (5 - (progress * 5)).ceil().clamp(1, 5);
          return Column(
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: CircularProgressIndicator(
                        value: 1.0 - progress,
                        strokeWidth: 3,
                        color: VaultColors.accent,
                        backgroundColor: VaultColors.borderDark,
                      ),
                    ),
                    Text(
                      '$secondsLeft',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Starting in $secondsLeft seconds',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: VaultColors.textMuted,
                  letterSpacing: 1,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
