import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../controllers/game_controller.dart';
import '../model/chess_piece.dart';
import 'chess_piece_glyph.dart';
import 'tap_scale.dart';

/// Asks which piece a pawn should become. Returns null if dismissed, or if
/// the promotion is called off, such as when time runs out.
Future<PieceType?> showPromotionPicker(
  BuildContext context,
  GameController controller,
) {
  return showGeneralDialog<PieceType>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cancel promotion',
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) => _PromotionPicker(controller: controller),
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeIn,
          ),
        ),
        child: child,
      ),
    ),
  );
}

class _PromotionPicker extends StatefulWidget {
  final GameController controller;

  const _PromotionPicker({required this.controller});

  @override
  State<_PromotionPicker> createState() => _PromotionPickerState();
}

class _PromotionPickerState extends State<_PromotionPicker> {
  late final bool _isWhite = widget.controller.isWhiteTurn;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_closeIfCalledOff);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_closeIfCalledOff);
    super.dispose();
  }

  void _closeIfCalledOff() {
    if (widget.controller.promotionSquare != null) return;
    final route = ModalRoute.of(context);
    // Already inactive when it is closing because the player chose a piece.
    if (route != null && route.isActive) {
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppColors.darkCardGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.glow(AppColors.primaryPurple),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Promote pawn',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final type in GameController.promotionChoices)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: TapScale(
                        key: ValueKey(type),
                        onTap: () => Navigator.of(context).pop(type),
                        child: Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.boardDark,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ChessPieceGlyph(
                            piece: ChessPiece(type, isWhite: _isWhite),
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
