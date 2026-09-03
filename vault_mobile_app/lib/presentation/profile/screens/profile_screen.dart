import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../common/widgets/vault_card.dart';
import '../../common/widgets/vault_button.dart';
import '../../common/widgets/vault_header.dart';
import '../../common/widgets/vault_text_field.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/theme_provider.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final _editFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isEditing = false;
  bool _isLoading = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic));
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileProvider>(context, listen: false).loadProfile();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaultColors.backgroundDark,
      body: Column(
        children: [
          VaultHeader(
            title: 'Profile',
            subtitle: 'Manage your account',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => context.push('/settings'),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: VaultColors.surfaceDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: VaultColors.borderDark),
                    ),
                    child: const Icon(
                      Icons.settings_rounded,
                      size: 20,
                      color: VaultColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Consumer<ThemeProvider>(
                  builder: (context, themeProvider, _) {
                    final isDark = themeProvider.isDark;
                    return GestureDetector(
                      onTap: () => themeProvider.toggleTheme(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: VaultColors.surfaceDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: VaultColors.borderDark),
                        ),
                        child: Icon(
                          isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                          color: VaultColors.gold,
                          size: 20,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: Consumer<ProfileProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && provider.user == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: VaultColors.accent, strokeWidth: 2.5),
                  );
                }
                final user = provider.user;
                if (user != null && _isEditing && _nameController.text.isEmpty) {
                  _nameController.text = user.fullName ?? '';
                  _usernameController.text = user.username;
                }
                return FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      child: Column(
                        children: [
                          _buildAvatar(user?.username ?? 'U'),
                          const SizedBox(height: 16),
                          Text(
                            user?.fullName ?? user?.username ?? 'User',
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? '',
                            style: GoogleFonts.inter(
                              color: VaultColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          if (user?.isVerified == true) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: VaultColors.success.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: VaultColors.success.withValues(alpha: 0.3)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified_rounded, size: 14, color: VaultColors.success),
                                  SizedBox(width: 4),
                                  Text(
                                    'Verified',
                                    style: TextStyle(
                                      color: VaultColors.success,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          _buildInfoSection(user),
                          const SizedBox(height: 16),
                          _buildEditSection(),
                          const SizedBox(height: 16),
                          _buildPasswordSection(),
                          const SizedBox(height: 16),
                          _buildDangerZone(),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String name) {
    final initials =
        name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [VaultColors.primaryLight, VaultColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: VaultColors.primary.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.inter(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection(dynamic user) {
    return VaultCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Account Info'),
          const SizedBox(height: 16),
          _buildInfoRow(Icons.person_outline_rounded, 'Name', user?.fullName ?? 'Not set'),
          _buildInfoRow(Icons.alternate_email_rounded, 'Username', user?.username ?? ''),
          _buildInfoRow(Icons.email_outlined, 'Email', user?.email ?? ''),
          _buildInfoRow(
            Icons.calendar_today_rounded,
            'Member Since',
            user?.createdAt != null
                ? '${user!.createdAt.day}/${user.createdAt.month}/${user.createdAt.year}'
                : 'N/A',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: VaultColors.primaryLight.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: VaultColors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    color: VaultColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditSection() {
    return VaultCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('Edit Profile'),
          const SizedBox(height: 16),
          if (_isEditing)
            Form(
              key: _editFormKey,
              child: Column(
                children: [
                  VaultTextField(
                    label: 'Full Name',
                    controller: _nameController,
                    prefixIcon: const Icon(Icons.person_outline_rounded, color: VaultColors.textMuted, size: 20),
                  ),
                  const SizedBox(height: 14),
                  VaultTextField(
                    label: 'Username',
                    controller: _usernameController,
                    validator: Validators.username,
                    prefixIcon: const Icon(Icons.alternate_email_rounded, color: VaultColors.textMuted, size: 20),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: VaultButton(
                          label: 'Save',
                          icon: Icons.check_rounded,
                          isLoading: _isLoading,
                          onPressed: _handleUpdateProfile,
                          height: 48,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: VaultButton(
                          label: 'Cancel',
                          style: VaultButtonStyle.ghost,
                          onPressed: () => setState(() => _isEditing = false),
                          height: 48,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            VaultButton(
              label: 'Edit Profile',
              icon: Icons.edit_rounded,
              style: VaultButtonStyle.ghost,
              onPressed: () => setState(() => _isEditing = true),
            ),
        ],
      ),
    );
  }

  Widget _buildPasswordSection() {
    return VaultCard(
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel('Change Password'),
            const SizedBox(height: 16),
            VaultTextField(
              label: 'Current Password',
              controller: _currentPasswordController,
              obscureText: _obscureCurrent,
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: VaultColors.textMuted, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureCurrent ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: VaultColors.textMuted,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
              ),
            ),
            const SizedBox(height: 14),
            VaultTextField(
              label: 'New Password',
              controller: _newPasswordController,
              validator: Validators.password,
              obscureText: _obscureNew,
              prefixIcon: const Icon(Icons.lock_reset_rounded, color: VaultColors.textMuted, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNew ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: VaultColors.textMuted,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
            const SizedBox(height: 14),
            VaultTextField(
              label: 'Confirm New Password',
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              prefixIcon: const Icon(Icons.lock_outline_rounded, color: VaultColors.textMuted, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: VaultColors.textMuted,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            const SizedBox(height: 20),
            VaultButton(
              label: 'Update Password',
              icon: Icons.shield_rounded,
              isLoading: _isLoading,
              onPressed: _handleChangePassword,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerZone() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: VaultColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: VaultColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.warning_amber_rounded, color: VaultColors.error, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                'Danger Zone',
                style: GoogleFonts.inter(
                  color: VaultColors.error,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Permanently delete your account and all associated data.',
            style: GoogleFonts.inter(
              color: VaultColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          VaultButton(
            label: 'Delete Account',
            icon: Icons.delete_forever_rounded,
            color: VaultColors.error,
            style: VaultButtonStyle.outlined,
            onPressed: _handleDeleteAccount,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: VaultColors.gold,
        letterSpacing: 0.8,
      ),
    );
  }

  Future<void> _handleUpdateProfile() async {
    if (!_editFormKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final success = await Provider.of<ProfileProvider>(context, listen: false)
        .updateProfile(
      fullName: _nameController.text.trim(),
      username: _usernameController.text.trim(),
    );
    setState(() {
      _isLoading = false;
      _isEditing = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Profile updated successfully' : 'Failed to update profile'),
          backgroundColor: success ? VaultColors.success : VaultColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _handleChangePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    if (_newPasswordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Passwords do not match'),
          backgroundColor: VaultColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    final success = await Provider.of<ProfileProvider>(context, listen: false)
        .changePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );
    setState(() => _isLoading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? 'Password changed. Please login again.' : 'Failed to change password',
          ),
          backgroundColor: success ? VaultColors.success : VaultColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      if (success) {
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        Provider.of<AuthProvider>(context, listen: false).logout();
      }
    }
  }

  void _handleDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: VaultColors.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: VaultColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.warning_amber_rounded, color: VaultColors.error, size: 28),
              ),
              const SizedBox(height: 20),
              Text(
                'Delete Account',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: VaultColors.error,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'This action cannot be undone. All your data will be permanently deleted.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: VaultColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: VaultButton(
                      label: 'Cancel',
                      style: VaultButtonStyle.ghost,
                      onPressed: () => Navigator.pop(ctx),
                      height: 46,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VaultButton(
                      label: 'Delete',
                      color: VaultColors.error,
                      onPressed: () {
                        Navigator.pop(ctx);
                        Provider.of<AuthProvider>(context, listen: false).logout();
                      },
                      height: 46,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
