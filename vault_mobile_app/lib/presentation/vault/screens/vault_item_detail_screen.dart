import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../data/models/vault_item_model.dart';
import '../../common/widgets/vault_card.dart';
import '../../common/widgets/vault_button.dart';
import '../../common/widgets/vault_header.dart';
import '../providers/vault_provider.dart';

class VaultItemDetailScreen extends StatefulWidget {
  final String itemId;
  const VaultItemDetailScreen({super.key, required this.itemId});

  @override
  State<VaultItemDetailScreen> createState() => _VaultItemDetailScreenState();
}

class _VaultItemDetailScreenState extends State<VaultItemDetailScreen>
    with SingleTickerProviderStateMixin {
  VaultItemModel? _item;
  bool _isLoading = true;
  String? _error;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  static const _categoryMeta = {
    'chat': {'icon': Icons.chat_bubble_outline_rounded, 'color': VaultColors.chat, 'label': 'Chat'},
    'credential': {'icon': Icons.vpn_key_outlined, 'color': VaultColors.credential, 'label': 'Credential'},
    'password': {'icon': Icons.password_rounded, 'color': VaultColors.password, 'label': 'Password'},
    'note': {'icon': Icons.sticky_note_2_outlined, 'color': VaultColors.note, 'label': 'Note'},
  };

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _loadItem();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadItem() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final apiClient = ApiClient();
      final response = await apiClient.get(ApiEndpoints.vaultItem(widget.itemId));
      final item = VaultItemModel.fromJson(response.data);
      if (mounted) {
        setState(() {
          _item = item;
          _isLoading = false;
        });
        _animController.forward();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load vault item';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteItem() async {
    final confirmed = await showDialog<bool>(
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
                child: const Icon(Icons.delete_outline_rounded, color: VaultColors.error, size: 28),
              ),
              const SizedBox(height: 20),
              Text(
                'Delete Item',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'This action cannot be undone. The item and all its encrypted data will be permanently removed.',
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
                      onPressed: () => Navigator.of(ctx).pop(false),
                      height: 46,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: VaultButton(
                      label: 'Delete',
                      color: VaultColors.error,
                      onPressed: () => Navigator.of(ctx).pop(true),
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

    if (confirmed != true || !mounted) return;

    final provider = context.read<VaultProvider>();
    final success = await provider.deleteItem(widget.itemId);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Item deleted successfully'),
          backgroundColor: VaultColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Failed to delete item'),
          backgroundColor: VaultColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaultColors.backgroundDark,
      body: Column(
        children: [
          VaultHeader(
            title: _item?.title ?? 'Vault Item',
            subtitle: _item != null ? '${_item!.category[0].toUpperCase()}${_item!.category.substring(1)} item' : null,
            showBack: true,
            trailing: _item != null
                ? GestureDetector(
                    onTap: _deleteItem,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: VaultColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: VaultColors.error.withValues(alpha: 0.25)),
                      ),
                      child: const Icon(Icons.delete_outline_rounded, color: VaultColors.error, size: 20),
                    ),
                  )
                : null,
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: VaultColors.accent, strokeWidth: 2.5),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: VaultColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.error_outline_rounded, color: VaultColors.error, size: 36),
              ),
              const SizedBox(height: 20),
              Text(_error!, style: GoogleFonts.inter(color: VaultColors.textSecondary, fontSize: 15)),
              const SizedBox(height: 20),
              VaultButton(
                label: 'Retry',
                icon: Icons.refresh_rounded,
                onPressed: _loadItem,
                isExpanded: false,
              ),
            ],
          ),
        ),
      );
    }

    if (_item == null) {
      return Center(
        child: Text('Item not found', style: GoogleFonts.inter(color: VaultColors.textSecondary)),
      );
    }

    final meta = _categoryMeta[_item!.category] ??
        {'icon': Icons.lock_outline_rounded, 'color': VaultColors.accent, 'label': _item!.category};
    final color = meta['color'] as Color;
    final icon = meta['icon'] as IconData;
    final categoryLabel = meta['label'] as String;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            _buildHeroImage(color),
            const SizedBox(height: 20),
            _buildCategoryBadge(color, icon, categoryLabel),
            const SizedBox(height: 16),
            _buildMetadataCard(),
            if (_item!.isHidden) ...[
              const SizedBox(height: 12),
              _buildHiddenBanner(),
            ],
            if (_item!.coverImageFilename != null) ...[
              const SizedBox(height: 12),
              _buildCoverImageInfo(),
            ],
            if (_item!.stegoMetadata != null) ...[
              const SizedBox(height: 12),
              _buildStegoMetadataSection(_item!.stegoMetadata!),
            ],
            const SizedBox(height: 24),
            _buildActionsSection(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroImage(Color color) {
    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.18),
            VaultColors.surfaceDark,
            color.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(_categoryMeta[_item!.category]?['icon'] as IconData? ?? Icons.lock_outline_rounded, color: color, size: 36),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: VaultColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VaultColors.success.withValues(alpha: 0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shield_rounded, size: 12, color: VaultColors.success),
                  SizedBox(width: 4),
                  Text(
                    'Secured',
                    style: TextStyle(
                      color: VaultColors.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 16,
            left: 16,
            child: Text(
              _item!.title,
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBadge(Color color, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.inter(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataCard() {
    final created = _item!.createdAt.toLocal();
    final updated = _item!.updatedAt.toLocal();

    return VaultCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _buildMetaRow(
            icon: Icons.calendar_today_rounded,
            label: 'Created',
            value: _formatDate(created),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: VaultColors.borderDark),
          ),
          _buildMetaRow(
            icon: Icons.update_rounded,
            label: 'Last Updated',
            value: _formatDate(updated),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: VaultColors.borderDark),
          ),
          _buildMetaRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: _item!.category[0].toUpperCase() + _item!.category.substring(1),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: VaultColors.borderDark),
          ),
          _buildMetaRow(
            icon: Icons.tag_rounded,
            label: 'Item ID',
            value: _item!.id,
            isMonospace: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow({
    required IconData icon,
    required String label,
    required String value,
    bool isMonospace = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: VaultColors.textMuted),
        const SizedBox(width: 12),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: VaultColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: isMonospace
                ? GoogleFonts.firaCode(
                    fontSize: 13,
                    color: VaultColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  )
                : GoogleFonts.inter(
                    fontSize: 13,
                    color: VaultColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildHiddenBanner() {
    return VaultCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: VaultColors.warning.withValues(alpha: 0.08),
      border: Border.all(color: VaultColors.warning.withValues(alpha: 0.25)),
      child: const Row(
        children: [
          Icon(Icons.visibility_off_rounded, size: 18, color: VaultColors.warning),
          SizedBox(width: 10),
          Text(
            'Hidden from vault',
            style: TextStyle(
              color: VaultColors.warning,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverImageInfo() {
    return VaultCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.image_rounded, size: 18, color: VaultColors.accent),
          const SizedBox(width: 12),
          const Text(
            'Cover Image',
            style: TextStyle(
              fontSize: 13,
              color: VaultColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              _item!.coverImageFilename!,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: VaultColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStegoMetadataSection(String metadata) {
    return VaultCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: VaultColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.water_drop_outlined, color: VaultColors.accent, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                'Steganography Metadata',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: VaultColors.primaryDarker,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              metadata,
              style: GoogleFonts.firaCode(
                fontSize: 12,
                color: VaultColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: VaultButton(
                label: 'Decode',
                icon: Icons.lock_open_rounded,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Decode functionality coming soon'),
                      backgroundColor: VaultColors.accent,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: VaultButton(
                label: 'Share',
                icon: Icons.share_rounded,
                style: VaultButtonStyle.outlined,
                color: VaultColors.gold,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Share functionality coming soon'),
                      backgroundColor: VaultColors.gold,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: VaultButton(
                label: 'Download',
                icon: Icons.download_rounded,
                style: VaultButtonStyle.outlined,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Download functionality coming soon'),
                      backgroundColor: VaultColors.accent,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: VaultButton(
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                style: VaultButtonStyle.outlined,
                color: VaultColors.error,
                onPressed: _deleteItem,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} at $hour:${dt.minute.toString().padLeft(2, '0')} $amPm';
  }
}
