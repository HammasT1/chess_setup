import 'package:flutter/material.dart';
import '../constants.dart';
import 'chess_square.dart';

/// A red glow that pulses behind a king in check. It stays still when the
/// device is set to reduce motion.
class CheckPulse extends StatefulWidget {
  const CheckPulse({super.key});

  @override
  State<CheckPulse> createState() => _CheckPulseState();
}

class _CheckPulseState extends State<CheckPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final CurvedAnimation _pulse = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.5,
    end: 1,
  ).animate(_pulse);
  late final Animation<double> _scale = Tween<double>(
    begin: 0.85,
    end: 1.1,
  ).animate(_pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          width: ChessSquare.size,
          height: ChessSquare.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.checkRed,
                AppColors.checkRed.withValues(alpha: 0.35),
              ],
            ),
            boxShadow: AppColors.glow(
              AppColors.checkRed,
              blur: 12,
              opacity: 0.8,
              offset: Offset.zero,
            ),
          ),
        ),
      ),
    );
  }
}
