import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../common/widgets/vault_button.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> with SingleTickerProviderStateMixin {
  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  bool _isVerifying = false;
  bool _isVerified = false;
  int _resendCountdown = 60;
  Timer? _timer;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late AnimationController _successController;
  late Animation<double> _successScale;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.6)));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(CurvedAnimation(parent: _animController, curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic)));
    _successController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _successScale = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _successController, curve: Curves.elasticOut));
    _animController.forward();
    _startCountdown();
  }

  @override
  void dispose() {
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _timer?.cancel();
    _animController.dispose();
    _successController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _resendCountdown = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        t.cancel();
      }
    });
  }

  void _onotpChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _otpFocusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    if (_otpControllers.every((c) => c.text.length == 1)) {
      _verify();
    }
  }

  Future<void> _verify() async {
    setState(() => _isVerifying = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() { _isVerifying = false; _isVerified = true; });
      _successController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [VaultColors.backgroundDark, VaultColors.primaryDarker, VaultColors.backgroundDark]),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: _isVerified ? _buildSuccessView() : _buildOtpView(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: VaultColors.surfaceDark, borderRadius: BorderRadius.circular(12), border: Border.all(color: VaultColors.borderDark)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
          ),
          const SizedBox(height: 40),
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [VaultColors.primary, VaultColors.accent]),
              boxShadow: [BoxShadow(color: VaultColors.accent.withValues(alpha: 0.25), blurRadius: 24)],
            ),
            child: const Icon(Icons.mail_outline_rounded, size: 32, color: Colors.white),
          ),
          const SizedBox(height: 32),
          Text('Verify Email', style: GoogleFonts.playfairDisplay(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Enter the 6-digit code sent to your email', style: GoogleFonts.inter(fontSize: 15, color: VaultColors.textSecondary)),
          const SizedBox(height: 40),
          _buildOtpBoxes(),
          const SizedBox(height: 32),
          if (_isVerifying)
            const Center(child: CircularProgressIndicator(color: VaultColors.accent, strokeWidth: 2)),
          if (!_isVerifying) ...[
            Center(
              child: _resendCountdown > 0
                  ? Text('Resend code in ${_resendCountdown}s', style: GoogleFonts.inter(color: VaultColors.textMuted, fontSize: 13))
                  : GestureDetector(
                      onTap: () { _startCountdown(); },
                      child: Text('Resend Code', style: GoogleFonts.inter(color: VaultColors.accent, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOtpBoxes() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) => Container(
        width: 48, height: 56,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Focus(
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.backspace && _otpControllers[i].text.isEmpty && i > 0) {
              _otpControllers[i - 1].clear();
              _otpFocusNodes[i - 1].requestFocus();
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: TextField(
            controller: _otpControllers[i],
            focusNode: _otpFocusNodes[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: 1,
            style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: VaultColors.surfaceDark,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: VaultColors.borderDark)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: VaultColors.accent, width: 2)),
            ),
            onChanged: (v) => _onotpChanged(i, v),
          ),
        ),
      )),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _successScale,
              child: Container(
                width: 96, height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [VaultColors.success, Color(0xFF27AE60)]),
                  boxShadow: [BoxShadow(color: VaultColors.success.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 5)],
                ),
                child: const Icon(Icons.check_rounded, size: 48, color: Colors.white),
              ),
            ),
            const SizedBox(height: 40),
            Text('Verified!', style: GoogleFonts.playfairDisplay(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 12),
            Text('Your email has been verified successfully', style: GoogleFonts.inter(color: VaultColors.textSecondary, fontSize: 15)),
            const SizedBox(height: 48),
            VaultButton(label: 'Continue to VAULT', onPressed: () => context.go('/embed')),
          ],
        ),
      ),
    );
  }
}
