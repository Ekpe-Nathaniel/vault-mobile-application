import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../common/widgets/vault_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPage> _pages = const [
    _OnboardingPage(
      icon: Icons.lock_person_rounded,
      iconGradient: [VaultColors.primary, VaultColors.accent],
      title: 'Encrypt Your Secrets',
      description: 'Transform sensitive data into encrypted payloads using military-grade AES-256-GCM encryption before hiding them.',
    ),
    _OnboardingPage(
      icon: Icons.image_rounded,
      iconGradient: [VaultColors.accent, VaultColors.primaryLighter],
      title: 'Hide in Plain Sight',
      description: 'Embed encrypted data imperceptibly into ordinary images using advanced LSB steganography techniques.',
    ),
    _OnboardingPage(
      icon: Icons.shield_rounded,
      iconGradient: [VaultColors.gold, VaultColors.goldLight],
      title: 'Total Privacy',
      description: 'Only you can extract and decrypt. The stego image looks identical to the original — invisible to everyone else.',
    ),
  ];

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOutCubic);
    } else {
      _complete();
    }
  }

  Future<void> _complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.onboardedKey, true);
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/auth/login');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [VaultColors.backgroundDark, VaultColors.primaryDarker]),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: TextButton(
                  onPressed: _complete,
                  child: Text('Skip', style: GoogleFonts.inter(color: VaultColors.textSecondary, fontSize: 14)),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  itemBuilder: (_, i) => _buildPage(_pages[i]),
                ),
              ),
              _buildIndicators(),
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: VaultButton(
                  label: _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
                  onPressed: _nextPage,
                  icon: _currentPage == _pages.length - 1 ? Icons.arrow_forward_rounded : null,
                ),
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(_OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120, height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: page.iconGradient),
              boxShadow: [BoxShadow(color: page.iconGradient[1].withValues(alpha: 0.25), blurRadius: 40, spreadRadius: 5)],
            ),
            child: Icon(page.icon, size: 52, color: Colors.white),
          ),
          const SizedBox(height: 48),
          Text(page.title, style: GoogleFonts.playfairDisplay(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(page.description, style: GoogleFonts.inter(fontSize: 15, color: VaultColors.textSecondary, height: 1.6), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pages.length, (i) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        width: i == _currentPage ? 32 : 8,
        height: 8,
        decoration: BoxDecoration(
          color: i == _currentPage ? VaultColors.accent : VaultColors.borderDark,
          borderRadius: BorderRadius.circular(4),
        ),
      )),
    );
  }
}

class _OnboardingPage {
  final IconData icon;
  final List<Color> iconGradient;
  final String title;
  final String description;
  const _OnboardingPage({required this.icon, required this.iconGradient, required this.title, required this.description});
}
