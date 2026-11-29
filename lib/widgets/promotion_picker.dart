import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../controllers/game_controller.dart';
import '../model/chess_piece.dart';
import 'chess_piece_glyph.dart';
import 'tap_scale.dart';

/// Asks which piece a pawn should become. Returns null if dismissed.
Future<PieceType?> showPromotionPicker(
  BuildContext context, {
  required bool isWhite,
}) {
  return showGeneralDialog<PieceType>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cancel promotion',
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) => _PromotionPicker(isWhite: isWhite),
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

class _PromotionPicker extends StatelessWidget {
  final bool isWhite;

  const _PromotionPicker({required this.isWhite});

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
                            piece: ChessPiece(type, isWhite: isWhite),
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
