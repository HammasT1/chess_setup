import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../model/game_result.dart';
import '../model/player.dart';
import 'fade_slide_wrapper.dart';
import 'tap_scale.dart';

/// Covers the game with its result and the choice of what to do next.
class GameResultOverlay extends StatefulWidget {
  final GameResult result;
  final Player white;
  final Player black;
  final VoidCallback onRematch;
  final VoidCallback onHome;

  const GameResultOverlay({
    super.key,
    required this.result,
    required this.white,
    required this.black,
    required this.onRematch,
    required this.onHome,
  });

  @override
  State<GameResultOverlay> createState() => _GameResultOverlayState();
}

class _GameResultOverlayState extends State<GameResultOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..forward();
  late final CurvedAnimation _card = _interval(0, 0.45, Curves.easeOutBack);
  late final CurvedAnimation _badge = _interval(0.2, 1, Curves.elasticOut);
  late final CurvedAnimation _text = _interval(0.35, 0.75);
  late final CurvedAnimation _buttons = _interval(0.55, 0.95);

  CurvedAnimation _interval(
    double begin,
    double end, [
    Curve curve = Curves.linear,
  ]) => CurvedAnimation(
    parent: _controller,
    curve: Interval(begin, end, curve: curve),
  );

  @override
  void dispose() {
    _card.dispose();
    _badge.dispose();
    _text.dispose();
    _buttons.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final winner = switch (widget.result.whiteWon) {
      true => widget.white,
      false => widget.black,
      null => null,
    };

    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Colors.black54),
        Center(
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1).animate(_card),
            child: Container(
              width: 290,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: AppColors.darkCardGradient,
                borderRadius: BorderRadius.circular(28),
                boxShadow: AppColors.glow(AppColors.primaryPurple, blur: 40),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _badge,
                    child: _ResultBadge(winner: winner),
                  ),
                  const SizedBox(height: 20),
                  FadeSlideWrapper(
                    animation: _text,
                    beginOffset: const Offset(0, 16),
                    child: Column(
                      children: [
                        Text(
                          winner == null ? 'Draw' : '${winner.name} wins',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.result.reason.description,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FadeSlideWrapper(
                    animation: _buttons,
                    beginOffset: const Offset(0, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ResultButton(
                            label: 'Home',
                            onTap: widget.onHome,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ResultButton(
                            label: 'Rematch',
                            isPrimary: true,
                            onTap: widget.onRematch,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The winner's avatar with a trophy, or a handshake for a draw.
class _ResultBadge extends StatelessWidget {
  final Player? winner;

  const _ResultBadge({required this.winner});

  @override
  Widget build(BuildContext context) {
    final winner = this.winner;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 92,
          height: 92,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.primaryGradient,
            boxShadow: AppColors.glow(AppColors.vsPink, opacity: 0.5),
          ),
          child: winner == null
              ? const Icon(
                  Icons.handshake_rounded,
                  color: Colors.white,
                  size: 44,
                )
              : CircleAvatar(backgroundImage: AssetImage(winner.avatar)),
        ),
        if (winner != null)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                ),
              ),
              child: const Icon(
                Icons.emoji_events,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultButton extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ResultButton({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return TapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPrimary ? null : Colors.white.withValues(alpha: 0.1),
          gradient: isPrimary ? AppColors.primaryGradient : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
