import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/logger.dart';
import '../../common/widgets/vault_button.dart';
import '../../common/widgets/vault_header.dart';
import '../../common/widgets/vault_text_field.dart';
import '../../history/providers/history_provider.dart';
import '../providers/steganography_provider.dart';

class EncodeScreen extends StatefulWidget {
  const EncodeScreen({super.key});

  @override
  State<EncodeScreen> createState() => _EncodeScreenState();
}

class _EncodeScreenState extends State<EncodeScreen>
    with SingleTickerProviderStateMixin {
  final _secretController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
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
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SteganographyProvider>().reset();
    });
  }

  @override
  void dispose() {
    _secretController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  void _pickImage(ImageSource source) {
    context.read<SteganographyProvider>().pickCoverImage(source: source);
  }

  Future<void> _encode() async {
    if (!_formKey.currentState!.validate()) return;
    final secret = _secretController.text.trim();
    final password = _passwordController.text.trim();
    final payload = password.isNotEmpty ? '$password\n$secret' : secret;
    final history = context.read<HistoryProvider>();
    final provider = context.read<SteganographyProvider>();
    await provider.encodeData(payload, password);
    history.add(
      HistoryEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: HistoryType.embed,
        status: provider.encodeState == StegoState.success
            ? HistoryStatus.success
            : HistoryStatus.failed,
        filename: provider.selectedCoverImage?.name ?? 'image',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VaultColors.backgroundDark,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: Consumer<SteganographyProvider>(
            builder: (context, provider, _) {
              return CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(
                    child: VaultHeader(
                      title: 'Embed',
                      subtitle: 'Hide secret data inside an image',
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildImageSection(provider),
                        const SizedBox(height: 24),
                        _buildFormSection(provider),
                        const SizedBox(height: 28),
                        _buildEncodeButton(provider),
                        if (provider.encodeState == StegoState.loading) ...[
                          const SizedBox(height: 24),
                          _buildProgressIndicator(),
                        ],
                        if (provider.encodeState == StegoState.success &&
                            provider.encodeResult != null) ...[
                          const SizedBox(height: 24),
                          _buildResultSection(provider),
                        ],
                        if (provider.encodeState == StegoState.error &&
                            provider.errorMessage != null) ...[
                          const SizedBox(height: 16),
                          _buildErrorBanner(provider.errorMessage!),
                        ],
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection(SteganographyProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cover Image',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: VaultColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        if (provider.selectedCoverImage != null)
          _buildImagePreview(provider.selectedCoverImage!)
        else
          _buildImagePicker(),
      ],
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: () => _showImageSourceSheet(),
      child: Container(
        width: double.infinity,
        height: 200,
        decoration: BoxDecoration(
          color: VaultColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: VaultColors.borderDark,
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: VaultColors.primaryLight.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: VaultColors.borderDark,
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.add_photo_alternate_outlined,
                size: 30,
                color: VaultColors.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Tap to select cover image',
              style: GoogleFonts.inter(
                color: VaultColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'JPG, PNG accepted',
              style: GoogleFonts.inter(
                color: VaultColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview(XFile image) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VaultColors.borderDark, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.file(
            File(image.path),
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          top: 10,
          right: 10,
          child: GestureDetector(
            onTap: () {
              context.read<SteganographyProvider>().reset();
              _secretController.clear();
              _passwordController.clear();
            },
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: VaultColors.backgroundDark.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: VaultColors.borderDark,
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: VaultColors.textSecondary,
                size: 20,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: VaultColors.backgroundDark.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: VaultColors.borderDark,
                width: 1,
              ),
            ),
            child: Text(
              image.name,
              style: GoogleFonts.inter(
                color: VaultColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Positioned(
          bottom: 10,
          right: 10,
          child: GestureDetector(
            onTap: () => _showImageSourceSheet(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: VaultColors.primary,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: VaultColors.primaryLight,
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.cameraswitch_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormSection(SteganographyProvider provider) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Secret Data',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: VaultColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          VaultTextField(
            label: 'Secret data to hide',
            hint: 'Enter your secret message...',
            controller: _secretController,
            maxLines: 5,
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 16, top: 16),
              child: Icon(
                Icons.vpn_key_outlined,
                color: VaultColors.textMuted,
                size: 20,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter secret data to encode';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Encryption Password',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: VaultColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          VaultTextField(
            label: 'Password',
            hint: 'Set an encryption password',
            controller: _passwordController,
            obscureText: _obscurePassword,
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              color: VaultColors.textMuted,
              size: 20,
            ),
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _obscurePassword = !_obscurePassword),
              child: Icon(
                _obscurePassword
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: VaultColors.textMuted,
                size: 20,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please set an encryption password';
              }
              if (value.trim().length < 4) {
                return 'Password must be at least 4 characters';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEncodeButton(SteganographyProvider provider) {
    final isDisabled = provider.selectedCoverImage == null ||
        provider.encodeState == StegoState.loading;

    return VaultButton(
      label: 'Encrypt & Embed',
      icon: Icons.lock_outline_rounded,
      isLoading: provider.encodeState == StegoState.loading,
      onPressed: isDisabled ? null : _encode,
      color: VaultColors.accent,
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: VaultColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VaultColors.borderDark, width: 1),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: VaultColors.accent,
              backgroundColor: VaultColors.borderDark,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Encrypting & embedding data...',
            style: GoogleFonts.inter(
              color: VaultColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'This may take a moment',
            style: GoogleFonts.inter(
              color: VaultColors.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultSection(SteganographyProvider provider) {
    final result = provider.encodeResult;
    if (result == null) return const SizedBox.shrink();

    final outputFilename =
        result['output_filename'] ?? result['filename'] ?? 'encoded_image.png';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: VaultColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: VaultColors.success.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: VaultColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: VaultColors.success.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: VaultColors.success,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Encoding Successful',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: VaultColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: VaultColors.primaryDarker,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: VaultColors.borderDark,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.image_rounded,
                  size: 18,
                  color: VaultColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    outputFilename.toString(),
                    style: GoogleFonts.firaCode(
                      fontSize: 13,
                      color: VaultColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (result['message'] != null) ...[
            const SizedBox(height: 10),
            Text(
              result['message'].toString(),
              style: GoogleFonts.inter(
                fontSize: 12,
                color: VaultColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: VaultButton(
                  label: 'Save',
                  icon: Icons.save_alt_rounded,
                  color: VaultColors.success,
                  onPressed: () => _saveStegoImageWithFeedback(provider),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: VaultButton(
                  label: 'Share',
                  icon: Icons.share_rounded,
                  style: VaultButtonStyle.outlined,
                  color: VaultColors.accent,
                  onPressed: () => _shareStegoImage(provider),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          VaultButton(
            label: 'Encode Another',
            icon: Icons.replay_rounded,
            style: VaultButtonStyle.ghost,
            color: VaultColors.textSecondary,
            onPressed: () {
              context.read<SteganographyProvider>().reset();
              _secretController.clear();
              _passwordController.clear();
            },
          ),
        ],
      ),
    );
  }

  Future<String?> _saveStegoImage(SteganographyProvider provider) async {
    final result = provider.encodeResult;
    final outputBytes = result?['output_bytes'];
    if (outputBytes is! String || outputBytes.isEmpty) return null;
    try {
      final bytes = base64Decode(outputBytes);
      final outputFilename =
          (result!['filename'] as String?) ?? 'encoded_image.png';
      final docsDir = await getApplicationDocumentsDirectory();
      final dir =
          Directory('${docsDir.path}${Platform.pathSeparator}vault_stego');
      await dir.create(recursive: true);
      final file =
          File('${dir.path}${Platform.pathSeparator}$outputFilename');
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (e) {
      AppLogger.error('EncodeScreen', 'Save stego image failed', e);
      return null;
    }
  }

  Future<void> _saveStegoImageWithFeedback(
    SteganographyProvider provider,
  ) async {
    final path = await _saveStegoImage(provider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          path != null ? 'Saved to $path' : 'Save failed',
          style: GoogleFonts.inter(fontWeight: FontWeight.w500),
        ),
        backgroundColor: path != null
            ? VaultColors.success
            : VaultColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _shareStegoImage(SteganographyProvider provider) async {
    final path = await _saveStegoImage(provider);
    if (path == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Share failed — no encoded image available'),
          backgroundColor: VaultColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'image/png')],
        subject: 'VAULT stego image',
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VaultColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: VaultColors.error.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: VaultColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: VaultColors.error,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: VaultColors.error,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: VaultColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: VaultColors.borderDark,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Select Image Source',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: VaultColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: VaultColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: VaultColors.borderDark,
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: VaultColors.accent,
                    ),
                  ),
                  title: Text(
                    'Gallery',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: VaultColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Choose from photo library',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: VaultColors.textMuted,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: VaultColors.primaryLight.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: VaultColors.borderDark,
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: VaultColors.primaryLight,
                    ),
                  ),
                  title: Text(
                    'Camera',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: VaultColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Take a new photo',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: VaultColors.textMuted,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
