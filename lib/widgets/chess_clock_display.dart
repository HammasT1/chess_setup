import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../controllers/chess_clock.dart';

/// One side's remaining time. It glows while running and turns red when low.
class ChessClockDisplay extends StatelessWidget {
  static const int _lowTimeSeconds = 20;

  final ChessClock clock;
  final bool isWhite;

  const ChessClockDisplay({
    super.key,
    required this.clock,
    required this.isWhite,
  });

  static String _format(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: clock,
      builder: (context, _) {
        final seconds = clock.secondsLeft(isWhite: isWhite);
        final isActive = clock.isRunningFor(isWhite: isWhite);
        final isLow = seconds <= _lowTimeSeconds;
        final inactiveColor = isLow
            ? AppColors.checkRed.withValues(alpha: 0.3)
            : Colors.white.withValues(alpha: 0.1);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            gradient: !isActive
                ? LinearGradient(colors: [inactiveColor, inactiveColor])
                : isLow
                ? const LinearGradient(
                    colors: [AppColors.checkRed, AppColors.vsPink],
                  )
                : AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isActive
                ? AppColors.glow(
                    isLow ? AppColors.checkRed : AppColors.primaryPurple,
                    blur: 16,
                    opacity: 0.4,
                    offset: const Offset(0, 4),
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.access_time_rounded,
                color: isActive ? Colors.white : Colors.white54,
                size: 18,
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.35),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  _format(seconds),
                  key: ValueKey(seconds),
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
