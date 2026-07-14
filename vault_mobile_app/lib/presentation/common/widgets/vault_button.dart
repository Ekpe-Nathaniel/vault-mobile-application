import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';

enum VaultButtonStyle { filled, outlined, text, ghost }

class VaultButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final VaultButtonStyle style;
  final bool isLoading;
  final bool isExpanded;
  final IconData? icon;
  final Color? color;
  final double height;

  const VaultButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = VaultButtonStyle.filled,
    this.isLoading = false,
    this.isExpanded = true,
    this.icon,
    this.color,
    this.height = 52,
  });

  @override
  State<VaultButton> createState() => _VaultButtonState();
}

class _VaultButtonState extends State<VaultButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.97).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final btnColor = widget.color ?? VaultColors.primary;
    final child = widget.isLoading
        ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: widget.style == VaultButtonStyle.filled ? Colors.white : btnColor))
        : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 8)],
            Text(widget.label, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15)),
          ]);

    ButtonStyle? btnStyle;
    switch (widget.style) {
      case VaultButtonStyle.filled:
        btnStyle = ElevatedButton.styleFrom(backgroundColor: btnColor, foregroundColor: Colors.white, minimumSize: Size(double.infinity, widget.height), elevation: 0, shadowColor: btnColor.withValues(alpha: 0.3), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(horizontal: 24));
      case VaultButtonStyle.outlined:
        btnStyle = OutlinedButton.styleFrom(foregroundColor: btnColor, minimumSize: Size(double.infinity, widget.height), side: BorderSide(color: btnColor, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));
      case VaultButtonStyle.text:
        btnStyle = TextButton.styleFrom(foregroundColor: btnColor, minimumSize: Size(0, widget.height), padding: const EdgeInsets.symmetric(horizontal: 16));
      case VaultButtonStyle.ghost:
        btnStyle = TextButton.styleFrom(foregroundColor: btnColor.withValues(alpha: 0.7), minimumSize: Size(0, widget.height), backgroundColor: btnColor.withValues(alpha: 0.08), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));
    }

    final btn = switch (widget.style) {
      VaultButtonStyle.filled => ElevatedButton(onPressed: widget.isLoading ? null : widget.onPressed, style: btnStyle, child: child),
      VaultButtonStyle.outlined => OutlinedButton(onPressed: widget.isLoading ? null : widget.onPressed, style: btnStyle, child: child),
      VaultButtonStyle.text => TextButton(onPressed: widget.isLoading ? null : widget.onPressed, style: btnStyle, child: child),
      VaultButtonStyle.ghost => TextButton(onPressed: widget.isLoading ? null : widget.onPressed, style: btnStyle, child: child),
    };

    return Listener(
      onPointerDown: (_) => _controller.forward(),
      onPointerUp: (_) => _controller.reverse(),
      onPointerCancel: (_) => _controller.reverse(),
      child: AnimatedBuilder(animation: _scaleAnim, builder: (_, child) => Transform.scale(scale: _scaleAnim.value, child: child), child: widget.isExpanded ? SizedBox(width: double.infinity, child: btn) : btn),
    );
  }
}
