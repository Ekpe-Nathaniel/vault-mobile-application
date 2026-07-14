import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../common/widgets/vault_button.dart';
import '../../common/widgets/vault_text_field.dart';
import '../../common/widgets/loading_overlay.dart';
import '../../auth/providers/auth_provider.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptTerms = false;
  double _passwordStrength = 0.0;
  String _strengthLabel = '';
  Color _strengthColor = VaultColors.error;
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
    _passwordController.addListener(_evaluatePassword);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _evaluatePassword() {
    final p = _passwordController.text;
    double s = 0;
    if (p.length >= 8) s += 0.25;
    if (p.length >= 12) s += 0.15;
    if (RegExp(r'[A-Z]').hasMatch(p)) s += 0.2;
    if (RegExp(r'[a-z]').hasMatch(p)) s += 0.15;
    if (RegExp(r'[0-9]').hasMatch(p)) s += 0.15;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(p)) s += 0.1;
    setState(() {
      _passwordStrength = s.clamp(0.0, 1.0);
      if (_passwordStrength < 0.3) { _strengthLabel = 'Weak'; _strengthColor = VaultColors.error; }
      else if (_passwordStrength < 0.6) { _strengthLabel = 'Fair'; _strengthColor = VaultColors.warning; }
      else if (_passwordStrength < 0.8) { _strengthLabel = 'Good'; _strengthColor = VaultColors.info; }
      else { _strengthLabel = 'Strong'; _strengthColor = VaultColors.success; }
    });
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please accept the terms'), backgroundColor: VaultColors.error));
      return;
    }
    final auth = context.read<AuthProvider>();
    await auth.signup(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text,
    );
    if (auth.isAuthenticated && mounted) {
      context.go('/auth/verify-email');
    } else if (auth.errorMessage != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.errorMessage!), backgroundColor: VaultColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (_, auth, _) => VaultLoadingOverlay(
        isLoading: auth.isLoading,
        child: Scaffold(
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
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 40),
                          Text('Create Account', style: GoogleFonts.playfairDisplay(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white)),
                          const SizedBox(height: 8),
                          Text('Start securing your data today', style: GoogleFonts.inter(fontSize: 15, color: VaultColors.textSecondary)),
                          const SizedBox(height: 36),
                          VaultTextField(
                            label: 'Full Name',
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            prefixIcon: const Icon(Icons.person_outline, size: 20, color: VaultColors.textMuted),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                          ),
                          const SizedBox(height: 16),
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
                          const SizedBox(height: 16),
                          VaultTextField(
                            label: 'Username',
                            controller: _usernameController,
                            prefixIcon: const Icon(Icons.alternate_email, size: 20, color: VaultColors.textMuted),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Username is required';
                              if (v.length < AppConstants.minUsernameLength) return 'Min ${AppConstants.minUsernameLength} characters';
                              if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v)) return 'Letters, numbers, underscore only';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          VaultTextField(
                            label: 'Password',
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            prefixIcon: const Icon(Icons.lock_outline, size: 20, color: VaultColors.textMuted),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: VaultColors.textMuted),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Password is required';
                              if (v.length < AppConstants.minPasswordLength) return 'Min ${AppConstants.minPasswordLength} characters';
                              return null;
                            },
                          ),
                          if (_passwordController.text.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _buildPasswordStrength(),
                          ],
                          const SizedBox(height: 16),
                          VaultTextField(
                            label: 'Confirm Password',
                            controller: _confirmController,
                            obscureText: _obscureConfirm,
                            prefixIcon: const Icon(Icons.lock_outline, size: 20, color: VaultColors.textMuted),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: VaultColors.textMuted),
                              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                            validator: (v) => v != _passwordController.text ? 'Passwords do not match' : null,
                          ),
                          const SizedBox(height: 16),
                          _buildTermsCheckbox(),
                          const SizedBox(height: 24),
                          VaultButton(label: 'Create Account', onPressed: _signup),
                          const SizedBox(height: 24),
                          _buildDivider(),
                          const SizedBox(height: 24),
                          VaultButton(
                            label: 'Continue with Google',
                            onPressed: () {},
                            style: VaultButtonStyle.outlined,
                            icon: Icons.g_mobiledata_rounded,
                          ),
                          const SizedBox(height: 32),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Already have an account? ', style: GoogleFonts.inter(color: VaultColors.textSecondary, fontSize: 14)),
                              GestureDetector(
                                onTap: () => Navigator.of(context).pop(),
                                child: Text('Sign In', style: GoogleFonts.inter(color: VaultColors.accent, fontSize: 14, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: VaultColors.borderDark)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text('OR', style: GoogleFonts.inter(color: VaultColors.textMuted, fontSize: 11, letterSpacing: 2)),
        ),
        const Expanded(child: Divider(color: VaultColors.borderDark)),
      ],
    );
  }

  Widget _buildPasswordStrength() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Password strength', style: GoogleFonts.inter(color: VaultColors.textMuted, fontSize: 12)),
            Text(_strengthLabel, style: GoogleFonts.inter(color: _strengthColor, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: _passwordStrength, backgroundColor: VaultColors.borderDark, valueColor: AlwaysStoppedAnimation(_strengthColor), minHeight: 4),
        ),
      ],
    );
  }

  Widget _buildTermsCheckbox() {
    return Row(
      children: [
        SizedBox(
          width: 24, height: 24,
          child: Checkbox(
            value: _acceptTerms,
            onChanged: (v) => setState(() => _acceptTerms = v ?? false),
            activeColor: VaultColors.accent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            side: const BorderSide(color: VaultColors.borderDark),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.inter(color: VaultColors.textSecondary, fontSize: 13),
              children: [
                const TextSpan(text: 'I agree to the '),
                const TextSpan(text: 'Terms of Service', style: TextStyle(color: VaultColors.accent, fontWeight: FontWeight.w600)),
                const TextSpan(text: ' and '),
                const TextSpan(text: 'Privacy Policy', style: TextStyle(color: VaultColors.accent, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
