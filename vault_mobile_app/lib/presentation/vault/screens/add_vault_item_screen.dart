import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../common/widgets/vault_button.dart';
import '../../common/widgets/vault_header.dart';
import '../../common/widgets/vault_text_field.dart';
import '../providers/vault_provider.dart';

class AddVaultItemScreen extends StatefulWidget {
  const AddVaultItemScreen({super.key});

  @override
  State<AddVaultItemScreen> createState() => _AddVaultItemScreenState();
}

class _AddVaultItemScreenState extends State<AddVaultItemScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedCategory = 'note';
  bool _isSaving = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  static const _categories = [
    {
      'value': 'chat',
      'label': 'Chat',
      'icon': Icons.chat_bubble_outline_rounded,
      'color': VaultColors.chat,
      'desc': 'Encrypted chat conversations',
    },
    {
      'value': 'credential',
      'label': 'Credential',
      'icon': Icons.vpn_key_outlined,
      'color': VaultColors.credential,
      'desc': 'Login credentials & tokens',
    },
    {
      'value': 'password',
      'label': 'Password',
      'icon': Icons.password_rounded,
      'color': VaultColors.password,
      'desc': 'Secure passwords & keys',
    },
    {
      'value': 'note',
      'label': 'Note',
      'icon': Icons.sticky_note_2_outlined,
      'color': VaultColors.note,
      'desc': 'Private notes & data',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<VaultProvider>();
    final success = await provider.createItem(
      title: _titleController.text.trim(),
      category: _selectedCategory,
      encryptedPayload: _contentController.text,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Item secured successfully',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: VaultColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Failed to create item',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: VaultColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaultColors.backgroundDark,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [VaultColors.primaryDark, VaultColors.backgroundDark],
                stops: [0.0, 0.35],
              ),
            ),
            child: Column(
              children: [
                const VaultHeader(
                  title: 'New Vault Item',
                  showBack: true,
                  subtitle: 'Encrypt & secure your data',
                ),
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Form(
                        key: _formKey,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                          children: [
                            _buildHeader(),
                            const SizedBox(height: 28),
                            _buildTitleField(),
                            const SizedBox(height: 24),
                            _buildCategorySection(),
                            const SizedBox(height: 24),
                            _buildContentField(),
                            const SizedBox(height: 32),
                            _buildSaveButton(),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isSaving) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: VaultColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: VaultColors.accent.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: VaultColors.accent,
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Secure New Data',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your data will be encrypted before saving.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: VaultColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Title',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: VaultColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        VaultTextField(
          label: 'Title',
          hint: 'e.g. Banking credentials',
          controller: _titleController,
          prefixIcon: const Icon(
            Icons.title_rounded,
            color: VaultColors.textMuted,
            size: 20,
          ),
          textCapitalization: TextCapitalization.sentences,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a title';
            }
            if (value.trim().length < 2) {
              return 'Title must be at least 2 characters';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: VaultColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.15,
          ),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            return _buildCategoryCard(_categories[index]);
          },
        ),
      ],
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> cat) {
    final isSelected = _selectedCategory == cat['value'];
    final color = cat['color'] as Color;

    return GestureDetector(
      onTap: () => setState(() => _selectedCategory = cat['value'] as String),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : VaultColors.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : VaultColors.borderDark,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                cat['icon'] as IconData,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              cat['label'] as String,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: isSelected ? color : Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              cat['desc'] as String,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: VaultColors.textMuted,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Secret Content',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: VaultColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        VaultTextField(
          label: 'Secret Content',
          hint: 'Enter the data you want to secure...',
          controller: _contentController,
          maxLines: 8,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 16, top: 16),
            child: Icon(
              Icons.lock_outline_rounded,
              color: VaultColors.textMuted,
              size: 20,
            ),
          ),
          textCapitalization: TextCapitalization.sentences,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter some content to secure';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return VaultButton(
      label: 'Secure & Save',
      icon: Icons.shield_rounded,
      isLoading: _isSaving,
      onPressed: _isSaving ? null : _saveItem,
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: VaultColors.backgroundDark.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: VaultColors.surfaceDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: VaultColors.borderDark),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: VaultColors.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const CircularProgressIndicator(
                  color: VaultColors.accent,
                  strokeWidth: 2.5,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Encrypting...',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Securing your data',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: VaultColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
