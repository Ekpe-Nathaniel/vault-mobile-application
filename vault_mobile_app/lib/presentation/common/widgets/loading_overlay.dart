import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class VaultLoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? message;

  const VaultLoadingOverlay({super.key, required this.isLoading, required this.child, this.message});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: VaultColors.backgroundDark.withValues(alpha: 0.85),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56, height: 56,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: VaultColors.surfaceDark, borderRadius: BorderRadius.circular(16), border: Border.all(color: VaultColors.borderDark)),
                    child: const CircularProgressIndicator(strokeWidth: 2.5, color: VaultColors.accent),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 20),
                    Text(message!, style: const TextStyle(color: VaultColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w500)),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
