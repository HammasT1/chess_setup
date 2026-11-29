import 'package:flutter/material.dart';
import '../constants.dart';

class ChessSquare extends StatelessWidget {
  static const double size = 36;

  final bool isLight;
  final bool isSelected;
  final bool isLegalTarget;
  final bool isCaptureTarget;
  final VoidCallback onTap;

  const ChessSquare({
    super.key,
    required this.isLight,
    required this.isSelected,
    required this.isLegalTarget,
    required this.isCaptureTarget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isLight ? AppColors.boardLight : AppColors.boardDark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        color: isSelected
            ? Color.lerp(baseColor, AppColors.primaryPurple, 0.65)
            : baseColor,
        child: isLegalTarget
            ? Center(child: _MoveMarker(isCapture: isCaptureTarget))
            : null,
      ),
    );
  }
}

/// Pops in as a glowing dot for a normal move or a ring for a capture.
class _MoveMarker extends StatelessWidget {
  final bool isCapture;

  const _MoveMarker({required this.isCapture});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: isCapture
          ? Container(
              width: 33,
              height: 33,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.vsPink, width: 3),
              ),
            )
          : Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
                boxShadow: AppColors.glow(
                  AppColors.primaryPurple,
                  blur: 8,
                  opacity: 0.8,
                  offset: Offset.zero,
                ),
              ),
            ),
    );
  }
}
