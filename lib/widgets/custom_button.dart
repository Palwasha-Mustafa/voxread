import 'package:flutter/material.dart';

/// VoxRead — Reusable Button Widget
///
/// Usage examples:
///   VoxReadButton(label: 'Login', onPressed: () {})
///   VoxReadButton(label: 'Cancel', onPressed: () {}, type: ButtonType.secondary)
///   VoxReadButton(label: 'Delete', onPressed: () {}, type: ButtonType.danger)
///   VoxReadButton(label: 'Next', onPressed: () {}, customColor: Color(0xFF00C9A7))

enum ButtonType { primary, secondary, danger }

class VoxReadButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonType type;
  final bool isLoading;
  final IconData? icon;
  final double height;
  final double? width;

  /// Override color — used in Onboarding where each slide has different color
  final Color? customColor;

  const VoxReadButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.type = ButtonType.primary,
    this.isLoading = false,
    this.icon,
    this.height = 56,
    this.width,
    this.customColor,
  });

  // ─── Default Colors ────────────────────────────────────────────────────────
  static const Color _purple  = Color(0xFF6C63FF);
  static const Color _coral   = Color(0xFFFF6584);
  static const Color _divider = Color(0xFF3A3A5C);

  Color get _bgColor {
    if (customColor != null) return customColor!;
    switch (type) {
      case ButtonType.primary:   return _purple;
      case ButtonType.secondary: return Colors.transparent;
      case ButtonType.danger:    return _coral;
    }
  }

  Color get _fgColor {
    switch (type) {
      case ButtonType.primary:   return Colors.white;
      case ButtonType.secondary: return customColor ?? _purple;
      case ButtonType.danger:    return Colors.white;
    }
  }

  BorderSide get _borderSide {
    switch (type) {
      case ButtonType.primary:   return BorderSide.none;
      case ButtonType.secondary: return const BorderSide(color: _divider, width: 1.5);
      case ButtonType.danger:    return BorderSide.none;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _bgColor,
          foregroundColor: _fgColor,
          disabledBackgroundColor: _bgColor.withOpacity(0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: _borderSide,
          ),
        ),
        child: isLoading
            ? SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: _fgColor,
            strokeWidth: 2,
          ),
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: _fgColor),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _fgColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}