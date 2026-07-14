import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../common/widgets/vault_button.dart';
import '../../common/widgets/vault_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _emailSent = false;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.6)));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(CurvedAnimation(parent: _animController, curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic)));
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() { _isLoading = false; _emailSent = true; });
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: _emailSent ? _buildSuccessView() : _buildFormView(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormView() {
    return Form(
      key: _formKey,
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
              color: VaultColors.warning.withValues(alpha: 0.1),
              border: Border.all(color: VaultColors.warning.withValues(alpha: 0.2)),
            ),
            child: const Icon(Icons.lock_reset_rounded, size: 32, color: VaultColors.warning),
          ),
          const SizedBox(height: 32),
          Text('Reset Password', style: GoogleFonts.playfairDisplay(fontSize: 30, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Enter your email and we\'ll send you a reset link', style: GoogleFonts.inter(fontSize: 15, color: VaultColors.textSecondary, height: 1.5)),
          const SizedBox(height: 40),
          VaultTextField(
            label: 'Email',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined, size: 20, color: VaultColors.textMuted),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Email is required';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return 'Invalid email';
              return null;
            },
          ),
          const SizedBox(height: 24),
          VaultButton(label: 'Send Reset Link', onPressed: _submit, isLoading: _isLoading),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Column(
      children: [
        const SizedBox(height: 80),
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VaultColors.success.withValues(alpha: 0.1),
            border: Border.all(color: VaultColors.success.withValues(alpha: 0.3)),
          ),
          child: const Icon(Icons.mark_email_read_rounded, size: 40, color: VaultColors.success),
        ),
        const SizedBox(height: 32),
        Text('Check Your Email', style: GoogleFonts.playfairDisplay(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 12),
        Text('We\'ve sent a password reset link to', style: GoogleFonts.inter(color: VaultColors.textSecondary, fontSize: 14)),
        const SizedBox(height: 4),
        Text(_emailController.text, style: GoogleFonts.inter(color: VaultColors.accent, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 40),
        VaultButton(label: 'Back to Sign In', onPressed: () => Navigator.of(context).popUntil((r) => r.settings.name == '/auth/login')),
        const SizedBox(height: 16),
        VaultButton(
          label: 'Resend Email',
          onPressed: _submit,
          style: VaultButtonStyle.text,
        ),
      ],
    );
  }
}
